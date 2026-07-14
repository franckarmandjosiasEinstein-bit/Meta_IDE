//seia_ide/lib/state/orchestration_state.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/contract.dart';
import '../engine/security_checker.dart';
import '../data/hardware_catalog.dart';
import 'schematic_state.dart';
import 'committed_state.dart';
import 'security_state.dart';

class OrchestrationState extends ChangeNotifier {
  final SchematicState schematicState;
  final CommittedState committedState;
  final SecurityState securityState;
  Timer? _debounceTimer;

  OrchestrationState({
    required this.schematicState,
    required this.committedState,
    required this.securityState,
  }) {
    schematicState.addListener(_onSchematicChanged);
  }

  void _onSchematicChanged() {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () async {
      final checker = SecurityChecker(
        parts: schematicState.parts,
        connections: schematicState.connections,
        contract: schematicState.contract,
        hardwareCatalog: HardwareCatalog(),
      );
      final alerts = await checker.check();
      securityState.updateAlerts(alerts);
    });
  }

  Future<bool> submitChanges() async {
    if (!securityState.canCompile()) {
      debugPrint('❌ Impossible de valider : alertes critiques en cours');
      return false;
    }
    committedState.commit(
      parts: schematicState.parts,
      connections: schematicState.connections,
      contract: schematicState.contract,
    );
    debugPrint('✅ Changements validés');
    return true;
  }

  void revertChanges() {
    schematicState.loadWokwiProject({
      'parts': committedState.committedParts.map((p) => p.toJson()).toList(),
      'connections': committedState.committedConnections
          .map((c) => c.toWokwiFormat())
          .toList(),
    });
  }

  IoTContract exportToIoTContract() => committedState.toIoTContract();

  @override
  void dispose() {
    _debounceTimer?.cancel();
    schematicState.removeListener(_onSchematicChanged);
    super.dispose();
  }
}

