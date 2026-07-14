//seia_ide/lib/state/committed_state.dart
import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import '../models/diagram_models.dart';
import '../models/contract.dart';
import '../data/hardware_catalog.dart';

/// État validé (Committed State - ce qui est validé électriquement)
class CommittedState extends ChangeNotifier {
  List<DiagramPart> _committedParts = [];
  List<DiagramConnection> _committedConnections = [];
  IoTContract? _committedContract;
  bool _isLocked = false;

  List<DiagramPart> get committedParts => List.unmodifiable(_committedParts);
  List<DiagramConnection> get committedConnections =>
      List.unmodifiable(_committedConnections);
  IoTContract? get committedContract => _committedContract;
  bool get isLocked => _isLocked;

  void setLocked(bool locked) {
    _isLocked = locked;
    notifyListeners();
  }

  void commit({
    required List<DiagramPart> parts,
    required List<DiagramConnection> connections,
    IoTContract? contract,
  }) {
    _committedParts = List.from(parts);
    _committedConnections = List.from(connections);
    _committedContract = contract;
    notifyListeners();
  }

  void reset() {
    _committedParts.clear();
    _committedConnections.clear();
    _committedContract = null;
    _isLocked = false;
    notifyListeners();
  }

  /// CORRIGÉ : détection du master assouplie (gère aussi la Topologie A —
  /// PC maître direct sur un seul MCU, sans Raspberry Pi) ; seuls les
  /// composants de catégorie MCU sont comptés comme nœuds matériels.
  IoTContract toIoTContract() {
    final catalog = HardwareCatalog();
    final mcuParts = _committedParts.where((p) {
      final def = catalog.getComponentDef(p.type);
      return def?.category == 'MCU';
    }).toList();

    String? masterId;
    final rpi = mcuParts.firstWhereOrNull((p) => p.type == 'raspberry_pi_4');
    if (rpi != null) {
      masterId = rpi.id;
    } else if (mcuParts.length == 1) {
      masterId = mcuParts.first.id;
    }

    final slaveIds = mcuParts
        .where((p) => p.id != masterId)
        .map((p) => p.id)
        .toList();

    return IoTContract(
      contractVersion: '1.0',
      topology: Topology(
        communication: 'I2C/MQTT',
        masterNode: masterId,
        slaveNodes: slaveIds,
      ),
      hardwareNodes: mcuParts.map((part) {
        return HardwareNode(
          nodeId: part.id,
          mcuType: part.type,
          role: _getRole(part.id, masterId),
          pinsUsed: _getPinUsages(part.id, catalog),
        );
      }).toList(),
    );
  }

  String _getRole(String partId, String? masterId) {
    if (partId == masterId) return 'I2C Master & MQTT Bridge';
    return 'I2C Slave';
  }

  // CORRIGÉ : type réel de broche depuis HardwareCatalog au lieu d'un
  // 'digital_io' codé en dur pour toutes les broches.
  List<PinUsage> _getPinUsages(String partId, HardwareCatalog catalog) {
    final usages = <PinUsage>[];
    final part = _committedParts.firstWhereOrNull((p) => p.id == partId);
    if (part == null) return usages;

    for (final conn in _committedConnections) {
      String? pinName;
      String? connectedTo;

      if (conn.fromPartId == partId) {
        pinName = conn.fromPinName;
        connectedTo = '${conn.toPartId}:${conn.toPinName}';
      } else if (conn.toPartId == partId) {
        pinName = conn.toPinName;
        connectedTo = '${conn.fromPartId}:${conn.fromPinName}';
      }
      if (pinName == null || connectedTo == null) continue;

      final pinDef = catalog.getComponentDef(part.type)?.getPinById(pinName);

      usages.add(
        PinUsage(
          pin: pinName,
          type: pinDef?.type ?? 'digital_io',
          connectedTo: connectedTo,
        ),
      );
    }
    return usages;
  }
}
