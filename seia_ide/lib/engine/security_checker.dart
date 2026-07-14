// ============================================================
// FILE: lib/engine/security_checker.dart
// FIX : _checkCompatibilityMatrix() utilisait la matrice de la
//       broche SOURCE et cherchait si le type DESTINATION y figurait.
//       Le CdC §6.2 dit l'inverse : "le type de la broche SOURCE
//       figure dans la compatibility_matrix de la broche DESTINATION".
//       → on utilise maintenant la matrice du composant DESTINATION
//         et on vérifie que le type SOURCE y est autorisé.
// ============================================================

import 'package:collection/collection.dart';
import '../models/diagram_models.dart';
import '../models/contract.dart';
import '../data/hardware_catalog.dart';

/// Moteur de sécurité (CdC Section 6.2)
class SecurityChecker {
  final List<DiagramPart> parts;
  final List<DiagramConnection> connections;
  final IoTContract? contract;
  final HardwareCatalog hardwareCatalog;

  SecurityChecker({
    required this.parts,
    required this.connections,
    this.contract,
    required this.hardwareCatalog,
  });

  Future<List<SecurityAlert>> check() async {
    final alerts = <SecurityAlert>[];

    alerts.addAll(_checkConnectionRules());
    alerts.addAll(_checkCompatibilityMatrix()); // Règle centrale CdC §6.2
    alerts.addAll(_checkComponentRules());

    if (contract != null) {
      alerts.addAll(_checkTopologyRules());
    }

    return alerts;
  }

  List<SecurityAlert> _checkConnectionRules() {
    final alerts = <SecurityAlert>[];
    final graph = _buildConnectionGraph();

    final visited = <String>{};
    int netIndex = 1;

    for (final startPin in graph.keys) {
      if (visited.contains(startPin)) continue;

      final net = <String>{};
      final stack = [startPin];

      while (stack.isNotEmpty) {
        final current = stack.removeLast();
        if (visited.add(current)) {
          net.add(current);
          stack.addAll(graph[current] ?? {});
        }
      }

      if (net.isNotEmpty) {
        _checkNetRules(net, netIndex, alerts);
        netIndex++;
      }
    }

    return alerts;
  }

  Map<String, Set<String>> _buildConnectionGraph() {
    final graph = <String, Set<String>>{};

    for (final conn in connections) {
      final fromPin = '${conn.fromPartId}:${conn.fromPinName}';
      final toPin = '${conn.toPartId}:${conn.toPinName}';

      graph.putIfAbsent(fromPin, () => {}).add(toPin);
      graph.putIfAbsent(toPin, () => {}).add(fromPin);
    }

    return graph;
  }

  void _checkNetRules(
    Set<String> net,
    int netIndex,
    List<SecurityAlert> alerts,
  ) {
    final pinInfos = <String, ({String type, String? domain})>{};
    for (final pin in net) {
      final info = _getPinInfo(pin);
      if (info != null) {
        pinInfos[pin] = info;
      }
    }

    final types = <String>{};
    for (final info in pinInfos.values) {
      types.add(info.type);
    }

    // Règle 1 : court-circuit par domaine (VDD != VDDA)
    if (_hasPower(types) && types.contains('gnd')) {
      final powerDomains = pinInfos.values
          .where((info) => info.type.startsWith('power_'))
          .map((info) => info.domain)
          .toSet();
      final gndDomains = pinInfos.values
          .where((info) => info.type == 'gnd')
          .map((info) => info.domain)
          .toSet();

      for (final powerDomain in powerDomains) {
        for (final gndDomain in gndDomains) {
          if (powerDomain != null &&
              gndDomain != null &&
              powerDomain == gndDomain) {
            alerts.add(
              SecurityAlert(
                severity: 'critical',
                code: 'SHORT_CIRCUIT',
                message:
                    'Net $netIndex: Court-circuit detecte dans le domaine '
                    '$powerDomain (alimentation + masse) !',
              ),
            );
            return;
          }
        }
      }
    }

    // Règle 2 : conflit de tension par domaine
    if (types.contains('power_5v') && types.contains('power_3v3')) {
      final power5vDomains = pinInfos.values
          .where((info) => info.type == 'power_5v')
          .map((info) => info.domain)
          .toSet();
      final power3v3Domains = pinInfos.values
          .where((info) => info.type == 'power_3v3')
          .map((info) => info.domain)
          .toSet();

      for (final domain in power5vDomains.intersection(power3v3Domains)) {
        alerts.add(
          SecurityAlert(
            severity: 'critical',
            code: 'VOLTAGE_MISMATCH',
            message:
                'Net $netIndex: Conflit de tension dans le domaine $domain '
                '(5V + 3.3V). Convertisseur de niveau requis.',
          ),
        );
      }
    }

    // Règle 3 : UART TX-TX ou RX-RX
    final txCount = pinInfos.values.where((i) => i.type == 'uart_tx').length;
    final rxCount = pinInfos.values.where((i) => i.type == 'uart_rx').length;

    if (txCount >= 2) {
      alerts.add(
        SecurityAlert(
          severity: 'critical',
          code: 'UART_COLLISION',
          message:
              'Net $netIndex: $txCount broches TX connectees ensemble. '
              'Il faut TX vers RX.',
        ),
      );
    }
    if (rxCount >= 2) {
      alerts.add(
        SecurityAlert(
          severity: 'critical',
          code: 'UART_COLLISION',
          message:
              'Net $netIndex: $rxCount broches RX connectees ensemble. '
              'Il faut TX vers RX.',
        ),
      );
    }
    // Règle I2C SDA>2/SCL>2 supprimée (faux positif sur bus multi-esclaves).
  }

  // Méthode synchrone unique, firstWhereOrNull partout.
  ({String type, String? domain})? _getPinInfo(String pinKey) {
    final segments = pinKey.split(':');
    if (segments.length != 2) return null;

    final partId = segments[0];
    final pinId = segments[1];

    final part = parts.firstWhereOrNull((p) => p.id == partId);
    if (part == null) return null;

    final componentDef = hardwareCatalog.getComponentDef(part.type);
    if (componentDef == null) return null;

    final pinDef = componentDef.getPinById(pinId);
    if (pinDef == null) return null;

    return (type: pinDef.type, domain: pinDef.domain);
  }

  /// Règle centrale CdC §6.2.
  ///
  /// Pour chaque connexion on vérifie que le TYPE DE LA BROCHE SOURCE figure
  /// dans la compatibility_matrix DE LA BROCHE DESTINATION (repli sur la
  /// matrice globale si le composant destination n'a pas sa propre matrice).
  ///
  /// CORRECTION v3→v4 :
  ///   Le code v3 utilisait la matrice de la broche SOURCE et vérifiait si le
  ///   type DESTINATION y était autorisé — sens INVERSE de ce que dit le CdC.
  ///   Exemple du problème : gnd → passive
  ///     • Ancien code : arduinoMatrix["gnd"] = ["gnd"]
  ///                     "passive" absent → FAUSSE ALERTE PIN_TYPE_INCOMPATIBLE
  ///     • Code corrigé : globalMatrix["passive"] = ["digital_io","power_5v",
  ///                       "power_3v3","gnd"]
  ///                     "gnd" présent → connexion valide ✓
  List<SecurityAlert> _checkCompatibilityMatrix() {
    final alerts = <SecurityAlert>[];

    for (final conn in connections) {
      final fromKey = '${conn.fromPartId}:${conn.fromPinName}';
      final toKey = '${conn.toPartId}:${conn.toPinName}';

      final fromInfo = _getPinInfo(fromKey);
      final toInfo = _getPinInfo(toKey);
      if (fromInfo == null || toInfo == null) continue;

      // Alerte broche not_connected (CdC §6.1)
      if (fromInfo.type == 'not_connected' || toInfo.type == 'not_connected') {
        alerts.add(
          SecurityAlert(
            severity: 'critical',
            code: 'NOT_CONNECTED_PIN',
            message:
                'Connexion interdite sur une broche not_connected : '
                '${conn.fromPartId}.${conn.fromPinName} vers '
                '${conn.toPartId}.${conn.toPinName}.',
          ),
        );
        continue;
      }

      // ---------------------------------------------------------------
      // CORRIGÉ : on interroge la matrice du composant DESTINATION.
      // On cherche si le TYPE SOURCE est dans la liste des types autorisés
      // à se connecter à ce type de broche destination.
      // ---------------------------------------------------------------
      final toPart = parts.firstWhereOrNull((p) => p.id == conn.toPartId);
      final toDef =
          toPart != null ? hardwareCatalog.getComponentDef(toPart.type) : null;

      final matrix = (toDef?.compatibilityMatrix.isNotEmpty == true)
          ? toDef!.compatibilityMatrix
          : hardwareCatalog.globalCompatibilityMatrix;

      // allowedSources = types SOURCE autorisés à se connecter à toInfo.type
      final allowedSources = matrix[toInfo.type];
      if (allowedSources == null || allowedSources.isEmpty) continue;

      if (!allowedSources.contains(fromInfo.type)) {
        alerts.add(
          SecurityAlert(
            severity: 'critical',
            code: 'PIN_TYPE_INCOMPATIBLE',
            message:
                'Connexion incompatible : ${conn.fromPartId}.${conn.fromPinName} '
                '(type: ${fromInfo.type}) vers ${conn.toPartId}.${conn.toPinName} '
                '(type: ${toInfo.type}). '
                'Types autorises en source pour ${toInfo.type} : '
                '${allowedSources.join(", ")}.',
          ),
        );
      }
    }

    return alerts;
  }

  List<SecurityAlert> _checkComponentRules() {
    final alerts = <SecurityAlert>[];

    for (final part in parts) {
      final componentDef = hardwareCatalog.getComponentDef(part.type);
      if (componentDef == null) continue;

      // Les MCU sont alimentés par USB/Jack : pas de vérif. alimentation.
      if (componentDef.category == 'MCU') continue;

      final powerDomains = componentDef.pins
          .where((p) => p.type.startsWith('power_'))
          .map((p) => p.domain)
          .toSet();

      for (final domain in powerDomains) {
        if (domain != null && !_hasDomainPowerConnection(part.id, domain)) {
          alerts.add(
            SecurityAlert(
              severity: 'warning',
              code: 'NO_POWER_DOMAIN',
              message:
                  'Composant ${part.id} (${part.type}): Aucune connexion '
                  'd alimentation pour le domaine $domain.',
            ),
          );
        }
      }

      final gndPins =
          componentDef.pins.where((p) => p.type == 'gnd').toList();
      if (gndPins.isNotEmpty && !_hasGroundConnection(part.id)) {
        alerts.add(
          SecurityAlert(
            severity: 'warning',
            code: 'NO_GROUND',
            message:
                'Composant ${part.id} (${part.type}): Aucune connexion '
                'de masse detectee.',
          ),
        );
      }
    }

    return alerts;
  }

  bool _hasPowerConnection(String partId) {
    return connections.any((conn) {
      if (conn.fromPartId != partId && conn.toPartId != partId) return false;
      final pinName =
          conn.fromPartId == partId ? conn.fromPinName : conn.toPinName;
      final pinInfo = _getPinInfo('$partId:$pinName');
      return pinInfo?.type.startsWith('power_') == true;
    });
  }

  bool _hasDomainPowerConnection(String partId, String? domain) {
    if (domain == null) return _hasPowerConnection(partId);
    return connections.any((conn) {
      if (conn.fromPartId != partId && conn.toPartId != partId) return false;
      final pinName =
          conn.fromPartId == partId ? conn.fromPinName : conn.toPinName;
      final pinInfo = _getPinInfo('$partId:$pinName');
      return pinInfo?.type.startsWith('power_') == true &&
          pinInfo?.domain == domain;
    });
  }

  bool _hasGroundConnection(String partId) {
    return connections.any((conn) {
      if (conn.fromPartId != partId && conn.toPartId != partId) return false;
      final pinName =
          conn.fromPartId == partId ? conn.fromPinName : conn.toPinName;
      final pinInfo = _getPinInfo('$partId:$pinName');
      return pinInfo?.type == 'gnd';
    });
  }

  bool _hasPower(Set<String> types) => types.any((t) => t.startsWith('power_'));

  List<SecurityAlert> _checkTopologyRules() {
    final alerts = <SecurityAlert>[];
    if (contract == null) return alerts;

    if (contract!.topology.masterNode != null &&
        contract!.topology.slaveNodes.isEmpty) {
      alerts.add(
        SecurityAlert(
          severity: 'warning',
          code: 'NO_SLAVES',
          message:
              'Topologie: Le noeud maitre ${contract!.topology.masterNode} '
              'n a aucun esclave.',
        ),
      );
    }

    for (final node in contract!.hardwareNodes) {
      if (!parts.any((p) => p.id == node.nodeId)) {
        alerts.add(
          SecurityAlert(
            severity: 'warning',
            code: 'MISSING_NODE',
            message:
                'Contrat: Le noeud ${node.nodeId} est declare mais n existe '
                'pas dans le schema.',
          ),
        );
      }
    }

    return alerts;
  }
}