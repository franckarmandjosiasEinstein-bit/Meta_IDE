//seia_ide/lib/engine/layout_engine.dart
import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import '../models/contract.dart';
import '../models/diagram_models.dart';

class RegistryEntry {
  final String diagramPartId;
  final String componentTypeId;
  RegistryEntry(this.diagramPartId, this.componentTypeId);
}

class LayoutResult {
  final List<DiagramPart> parts;
  final List<DiagramConnection> connections;
  LayoutResult(this.parts, this.connections);
}

class LayoutEngine {
  final double unitScale = 6.0;
  final Map<String, RegistryEntry> _registry = {};
  final Map<String, Offset> _positions = {};
  final Map<String, Size> _sizes = {};

  LayoutResult generate(IoTContract contract) {
    _buildIdRegistry(contract);
    _calculateHierarchicalLayout(contract);

    // 1. Instanciation des DiagramParts
    final parts = <DiagramPart>[];
    _registry.forEach((rawKey, entry) {
      final pos = _positions[entry.diagramPartId] ?? const Offset(1500, 1500);
      parts.add(
        DiagramPart(
          id: entry.diagramPartId,
          type: entry.componentTypeId,
          left: pos.dx,
          top: pos.dy,
        ),
      );
    });

    // 2. Génération des connexions avec dédoublonnage
    final connections = _generateConnections(contract);

    return LayoutResult(parts, connections);
  }

  /// ─── 1. REGISTRE D'IDENTIFIANTS ──────────────────────────────────────────
  void _buildIdRegistry(IoTContract contract) {
    final modelCounters = <String, int>{};

    for (final node in contract.hardwareNodes) {
      _registry[node.nodeId] = RegistryEntry(
        node.nodeId,
        _mapMcuType(node.mcuType),
      );

      for (final sensor in node.sensors) {
        String id = sensor.model;
        if (modelCounters.containsKey(id)) {
          modelCounters[id] = modelCounters[id]! + 1;
          id = '${sensor.model}_${modelCounters[id]}';
        } else {
          modelCounters[id] = 1;
        }
        // Clé brute (ex: "DHT22") -> ID stable (ex: "DHT22_1")
        _registry[sensor.model] = RegistryEntry(
          id,
          _mapSensorModel(sensor.model),
        );
      }
    }
  }

  /// ─── 2. PLACEMENT HIÉRARCHIQUE EN COUCHES ──────────────────────────────
  void _calculateHierarchicalLayout(IoTContract contract) {
    const double margeH = 40.0;
    const double yMaitre = 1000.0;
    const double ecartEsclaves = 300.0;
    const double ecartCapteurs = 200.0;
    const double centreX = 1500.0;

    final masterId = contract.topology.masterNode;
    final slaveIds = contract.topology.slaveNodes;

    final racineId =
        masterId ??
        (contract.hardwareNodes.length == 1
            ? contract.hardwareNodes.first.nodeId
            : null);

    if (racineId != null) {
      _placer(racineId, centreX, yMaitre);
      _placerCapteursSous(
        racineId,
        centreX,
        yMaitre + ecartCapteurs,
        contract,
        margeH,
      );
    }

    final noeudsEsclaves = contract.hardwareNodes
        .where((n) => slaveIds.contains(n.nodeId))
        .toList();
    if (noeudsEsclaves.isNotEmpty) {
      double largeurTotale =
          noeudsEsclaves.fold(0.0, (sum, n) => sum + _largeur(n.nodeId)) +
          margeH * (noeudsEsclaves.length - 1);
      double x = centreX - largeurTotale / 2;

      for (final node in noeudsEsclaves) {
        final w = _largeur(node.nodeId);
        _placer(node.nodeId, x + w / 2, yMaitre + ecartEsclaves);
        _placerCapteursSous(
          node.nodeId,
          x + w / 2,
          yMaitre + ecartEsclaves + ecartCapteurs,
          contract,
          margeH,
        );
        x += w + margeH;
      }
    }
  }

  void _placerCapteursSous(
    String parentId,
    double centreXParent,
    double y,
    IoTContract contract,
    double margeH,
  ) {
    final parentNode = contract.hardwareNodes.firstWhereOrNull(
      (n) => n.nodeId == parentId,
    );
    if (parentNode == null || parentNode.sensors.isEmpty) return;

    double largeurTotale =
        parentNode.sensors.fold(0.0, (sum, s) => sum + _largeur(s.model)) +
        margeH * (parentNode.sensors.length - 1);
    double x = centreXParent - largeurTotale / 2;

    for (final sensor in parentNode.sensors) {
      final entry = _registry[sensor.model]!;
      final w = _largeur(sensor.model);
      _placer(entry.diagramPartId, x + w / 2, y);
      x += w + margeH;
    }
  }

  void _placer(String diagramPartId, double centerX, double topY) {
    final w = _sizes[diagramPartId]?.width ?? 100.0;
    _positions[diagramPartId] = Offset(centerX - w / 2, topY);
  }

  double _largeur(String rawKey) {
    final entry = _registry[rawKey];
    if (entry == null) return 100.0;
    final pinData = ComponentPinDatabase.get(entry.componentTypeId);
    final w = (pinData?.size.width ?? 16.0) * unitScale;
    _sizes[entry.diagramPartId] = Size(
      w,
      (pinData?.size.height ?? 16.0) * unitScale,
    );
    return w;
  }

  /// ─── 3. GÉNÉRATEUR DE CONNEXIONS ───────────────────────────────────────
  List<DiagramConnection> _generateConnections(IoTContract contract) {
    final Set<String> dejaVus = {};
    final result = <DiagramConnection>[];

    for (final node in contract.hardwareNodes) {
      for (final pinUsage in node.pinsUsed) {
        final fromId = node.nodeId;
        final fromPin = pinUsage.pin;

        // Découpage sécurisé sur le PREMIER point
        final indexPoint = pinUsage.connectedTo.indexOf('.');
        if (indexPoint == -1) continue;

        final idBrutCible = pinUsage.connectedTo.substring(0, indexPoint);
        final pinCible = pinUsage.connectedTo.substring(indexPoint + 1);

        final entreeCible = _registry[idBrutCible];
        if (entreeCible == null) continue; // Résilience

        final toId = entreeCible.diagramPartId;

        // Dédoublonnage canonique
        final cle = (fromId.compareTo(toId) < 0)
            ? '$fromId:$fromPin|$toId:$pinCible'
            : '$toId:$pinCible|$fromId:$fromPin';

        if (dejaVus.contains(cle)) continue;
        dejaVus.add(cle);

        result.add(
          DiagramConnection(
            fromPartId: fromId,
            fromPinName: fromPin,
            toPartId: toId,
            toPinName: pinCible,
            color: _couleurParTypeDeBroche(pinUsage.type),
            routing: null, // Force le VisibilityGraph à faire le travail !
          ),
        );
      }
    }
    return result;
  }

  String _couleurParTypeDeBroche(String type) {
    if (type == 'gnd') return 'black';
    if (type.startsWith('power_')) return 'red';
    if (type == 'i2c_sda') return 'green';
    if (type == 'i2c_scl') return 'yellow';
    if (type == 'uart_tx') return 'blue';
    if (type == 'uart_rx') return 'cyan';
    return 'orange';
  }

  String _mapMcuType(String type) => type; // Déjà normé par l'IA
  String _mapSensorModel(String model) {
    final m = model.toUpperCase();
    if (m.contains('DHT') || m.contains('AM2302')) return 'wokwi-dht22';
    if (m.contains('LDR') || m.contains('PHOTORESISTOR')) return 'wokwi-ldr';
    if (m.contains('RELAY')) return 'wokwi-relay';
    if (m.contains('LCD')) return 'wokwi-lcd1602';
    if (m.contains('BUZZER')) return 'wokwi-buzzer';
    if (m.contains('BUTTON')) return 'wokwi-pushbutton';
    return 'wokwi-potentio'; // Fallback capteur générique
  }
}
