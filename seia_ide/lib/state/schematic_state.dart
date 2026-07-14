//seia_ide/lib/state/schematic_state.dart
import 'package:flutter/material.dart';
import '../models/diagram_models.dart';
import '../models/contract.dart';
import '../engine/security_checker.dart';
import '../data/hardware_catalog.dart';
import '../engine/routing/routing_engine.dart';
import '../engine/layout_engine.dart'; // 👈 NOUVEL IMPORT OBLIGATOIRE

class SchematicState extends ChangeNotifier {
  List<DiagramPart> _parts = [];
  List<DiagramConnection> _connections = [];
  List<SecurityAlert> _alerts = [];
  IoTContract? _contract;
  final HardwareCatalog _hardwareCatalog = HardwareCatalog();

  // 🧠 LE MOTEUR DE ROUTAGE OFFICIEL
  late final RoutingEngine routingEngine = RoutingEngine(state: this);

  String _topologyHash = '';

  List<DiagramPart> get parts => List.unmodifiable(_parts);
  List<DiagramConnection> get connections => List.unmodifiable(_connections);
  List<SecurityAlert> get alerts => List.unmodifiable(_alerts);
  IoTContract? get contract => _contract;
  HardwareCatalog get hardwareCatalog => _hardwareCatalog;

  String? _draggedPartId;
  String? get draggedPartId => _draggedPartId;

  void setDraggedPart(String? id) {
    if (_draggedPartId != id) {
      _draggedPartId = id;
      notifyListeners();
    }
  }

  Future<void> initialize() async {
    await _hardwareCatalog.initialize();
    _checkSecurity();
  }

  void loadWokwiProject(Map<String, dynamic> json) {
    _parts = (json['parts'] as List)
        .map((p) => DiagramPart.fromJson(p as Map<String, dynamic>))
        .toList();
    _connections = (json['connections'] as List)
        .map((c) => DiagramConnection.fromJson(c as List<dynamic>))
        .toList();
    routingEngine.invalidateGraph();
    _checkSecurity();
    notifyListeners();
  }

  void loadIoTContract(IoTContract contract) {
    _contract = contract;
    routingEngine.invalidateGraph();
    _checkSecurity();
    notifyListeners();
  }

  // 🚨 LA NOUVELLE MÉTHODE DE PLACEMENT AUTOMATIQUE
  void loadFromContract(IoTContract contract) {
    final layoutEngine = LayoutEngine();
    final result = layoutEngine.generate(contract);

    _parts = result.parts;
    _connections = result.connections;
    _contract = contract;

    routingEngine.invalidateGraph();
    _checkSecurity();
    notifyListeners();
  }

  void updatePartPosition(String id, double newLeft, double newTop) {
    final index = _parts.indexWhere((p) => p.id == id);
    if (index != -1) {
      _parts[index].left = newLeft;
      _parts[index].top = newTop;
      routingEngine.invalidateGraph();
      notifyListeners();
    }
  }

  void updatePartRotation(String id, double newRotate) {
    final index = _parts.indexWhere((p) => p.id == id);
    if (index != -1) {
      _parts[index].rotate = newRotate % 360;
      routingEngine.invalidateGraph();
      _maybeCheckSecurity();
      notifyListeners();
    }
  }

  void addConnection(DiagramConnection connection) {
    _connections.add(connection);
    _maybeCheckSecurity();
    notifyListeners();
  }

  void removeConnection(DiagramConnection connection) {
    _connections.remove(connection);
    _maybeCheckSecurity();
    notifyListeners();
  }

  void addPart(DiagramPart part) {
    _parts.add(part);
    routingEngine.invalidateGraph();
    _maybeCheckSecurity();
    notifyListeners();
  }

  void removePart(String id) {
    final index = _parts.indexWhere((p) => p.id == id);
    if (index != -1) {
      _parts.removeAt(index);
      _connections.removeWhere((c) => c.fromPartId == id || c.toPartId == id);
      routingEngine.invalidateGraph();
      _maybeCheckSecurity();
      notifyListeners();
    }
  }

  String _computeTopologyHash() {
    final sorted = List.of(_connections)
      ..sort(
        (
          a,
          b,
        ) => '${a.fromPartId}:${a.fromPinName}-${a.toPartId}:${a.toPinName}'
            .compareTo(
              '${b.fromPartId}:${b.fromPinName}-${b.toPartId}:${b.toPinName}',
            ),
      );
    return sorted
        .map(
          (c) =>
              '${c.fromPartId}:${c.fromPinName}|${c.toPartId}:${c.toPinName}',
        )
        .join(',');
  }

  void _maybeCheckSecurity() {
    final newHash = _computeTopologyHash();
    if (newHash == _topologyHash) return;
    _topologyHash = newHash;
    _checkSecurity();
  }

  Future<void> _checkSecurity() async {
    final checker = SecurityChecker(
      parts: _parts,
      connections: _connections,
      contract: _contract,
      hardwareCatalog: _hardwareCatalog,
    );
    _alerts = await checker.check();
    notifyListeners();
  }

  bool canCompile() => !_alerts.any((a) => a.severity == 'critical');

  Map<String, dynamic> toWokwiJson() {
    return {
      'version': 1,
      'parts': _parts.map((p) => p.toJson()).toList(),
      'connections': _connections.map((c) => c.toWokwiFormat()).toList(),
    };
  }
}
