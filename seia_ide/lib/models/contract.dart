//seia_ide/lib/models/contract.dart
import 'package:collection/collection.dart';

/// Alerte de sécurité (CdC Section 6.2)
class SecurityAlert {
  final String severity; // 'critical', 'warning', 'info'
  final String code; // 'SHORT_CIRCUIT', 'VOLTAGE_MISMATCH', etc.
  final String message; // Description lisible

  const SecurityAlert({
    required this.severity,
    required this.code,
    required this.message,
  });

  factory SecurityAlert.fromJson(Map<String, dynamic> json) {
    return SecurityAlert(
      severity: json['severity'] as String,
      code: json['code'] as String,
      message: json['message'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'severity': severity,
    'code': code,
    'message': message,
  };
}

/// Modèle d'une broche (depuis la fiche JSON - CdC Section 6.1)
class PinDef {
  final String id;
  final String type; // power_5v, gnd, i2c_sda, etc.
  final String? label;
  final String? notes;
  final String? domain; // VDD, VDDA, VBAT, etc.

  PinDef({
    required this.id,
    required this.type,
    this.label,
    this.notes,
    this.domain,
  });

  factory PinDef.fromJson(Map<String, dynamic> json) {
    return PinDef(
      id: json['id'] as String,
      type: json['type'] as String,
      label: json['label'] as String?,
      notes: json['notes'] as String?,
      domain: json['domain'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'label': label,
    'notes': notes,
    'domain': domain,
  };
}

/// Modèle d'un composant (fiche technique - CdC Section 6.1)
class ComponentDef {
  final String componentId;
  final String category; // MCU, Sensor, Actuator, etc.
  final String? operatingVoltage;
  final int? maxCurrentPerPinMA;
  final String source;
  final List<PinDef> pins;
  final Map<String, List<String>> compatibilityMatrix;

  ComponentDef({
    required this.componentId,
    required this.category,
    this.operatingVoltage,
    this.maxCurrentPerPinMA,
    required this.source,
    required this.pins,
    this.compatibilityMatrix = const {},
  });

  factory ComponentDef.fromJson(Map<String, dynamic> json) {
    return ComponentDef(
      componentId: json['component_id'] as String,
      category: json['category'] as String,
      operatingVoltage: json['operating_voltage'] as String?,
      maxCurrentPerPinMA: json['max_current_per_pin_mA'] as int?,
      source: json['source'] as String,
      pins: (json['pins'] as List<dynamic>)
          .map((p) => PinDef.fromJson(p as Map<String, dynamic>))
          .toList(),
      compatibilityMatrix:
          (json['compatibility_matrix'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(
              k,
              (v as List<dynamic>).map((e) => e as String).toList(),
            ),
          ) ??
          {},
    );
  }

  Map<String, dynamic> toJson() => {
    'component_id': componentId,
    'category': category,
    'operating_voltage': operatingVoltage,
    'max_current_per_pin_mA': maxCurrentPerPinMA,
    'source': source,
    'pins': pins.map((p) => p.toJson()).toList(),
    'compatibility_matrix': compatibilityMatrix,
  };

  // CORRIGÉ : firstWhereOrNull au lieu de try/catch
  PinDef? getPinById(String id) => pins.firstWhereOrNull((pin) => pin.id == id);
}

/// Modèle du catalogue des composants
class ComponentCatalog {
  final List<ComponentDef> components;
  final Map<String, List<String>> globalCompatibilityMatrix;

  ComponentCatalog({
    required this.components,
    required this.globalCompatibilityMatrix,
  });

  factory ComponentCatalog.fromJson(Map<String, dynamic> json) {
    return ComponentCatalog(
      components: (json['components'] as List<dynamic>)
          .map((c) => ComponentDef.fromJson(c as Map<String, dynamic>))
          .toList(),
      globalCompatibilityMatrix:
          (json['compatibility_matrix'] as Map<String, dynamic>).map(
            (key, value) => MapEntry(
              key,
              (value as List<dynamic>).map((e) => e as String).toList(),
            ),
          ),
    );
  }

  ComponentDef? getComponentById(String componentId) =>
      components.firstWhereOrNull((c) => c.componentId == componentId);
}

/// Topologie du système (CdC Section 5.3 - Listing 1)
class Topology {
  final String? masterNode;
  final List<String> slaveNodes;
  final String? cloudUiNode;
  final String communication;

  Topology({
    this.masterNode,
    this.slaveNodes = const [],
    this.cloudUiNode,
    required this.communication,
  });

  factory Topology.fromJson(Map<String, dynamic> json) {
    return Topology(
      masterNode: json['master_node'] as String?,
      slaveNodes:
          (json['slave_nodes'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      cloudUiNode: json['cloud_ui_node'] as String?,
      communication: json['communication'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'master_node': masterNode,
    'slave_nodes': slaveNodes,
    'cloud_ui_node': cloudUiNode,
    'communication': communication,
  };
}

/// Utilisation d'une broche (CdC Section 5.3)
class PinUsage {
  final String pin;
  final String type;
  final String connectedTo;

  PinUsage({required this.pin, required this.type, required this.connectedTo});

  factory PinUsage.fromJson(Map<String, dynamic> json) {
    return PinUsage(
      pin: json['pin'] as String,
      type: json['type'] as String,
      connectedTo: json['connected_to'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'pin': pin,
    'type': type,
    'connected_to': connectedTo,
  };
}

/// Capteur (CdC Section 5.3)
class Sensor {
  final String type;
  final String model;
  final String connection;
  final String unit;

  Sensor({
    required this.type,
    required this.model,
    required this.connection,
    required this.unit,
  });

  factory Sensor.fromJson(Map<String, dynamic> json) {
    return Sensor(
      type: json['type'] as String,
      model: json['model'] as String,
      connection: json['connection'] as String,
      unit: json['unit'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'model': model,
    'connection': connection,
    'unit': unit,
  };
}

/// Modèle de Machine Learning (CdC Section 7)
class MLModel {
  final String mode;
  final String algorithm;
  final String target;
  final String artifactFormat;
  final String trainingHost;
  final String deploymentTarget;

  MLModel({
    required this.mode,
    required this.algorithm,
    required this.target,
    required this.artifactFormat,
    required this.trainingHost,
    required this.deploymentTarget,
  });

  factory MLModel.fromJson(Map<String, dynamic> json) {
    return MLModel(
      mode: json['mode'] as String,
      algorithm: json['algorithm'] as String,
      target: json['target'] as String,
      artifactFormat: json['artifact_format'] as String,
      trainingHost: json['training_host'] as String,
      deploymentTarget: json['deployment_target'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'mode': mode,
    'algorithm': algorithm,
    'target': target,
    'artifact_format': artifactFormat,
    'training_host': trainingHost,
    'deployment_target': deploymentTarget,
  };
}

/// Nœud matériel (MCU ou périphérique - CdC Section 5.3)
/// CORRIGÉ (Algo D) : sensors et securityAlerts déplacés ICI (par nœud),
/// conformément au Listing 1 du CdC §5.3 — ils n'étaient avant qu'au niveau
/// racine d'IoTContract, ce qui ne correspondait pas au contrat JSON exemple.
class HardwareNode {
  final String nodeId;
  final String mcuType;
  final String role;
  final String? componentSheetRef;
  final List<PinUsage> pinsUsed;
  final List<Sensor> sensors;
  final List<SecurityAlert> securityAlerts;
  final List<MLModel>? mlModels;
  final String? codeCpp;
  final String? codePython;

  HardwareNode({
    required this.nodeId,
    required this.mcuType,
    required this.role,
    this.componentSheetRef,
    this.pinsUsed = const [],
    this.sensors = const [],
    this.securityAlerts = const [],
    this.mlModels,
    this.codeCpp,
    this.codePython,
  });

  factory HardwareNode.fromJson(Map<String, dynamic> json) {
    return HardwareNode(
      nodeId: json['node_id'] as String,
      mcuType: json['mcu_type'] as String,
      role: json['role'] as String,
      componentSheetRef: json['component_sheet_ref'] as String?,
      pinsUsed:
          (json['pins_used'] as List<dynamic>?)
              ?.map((p) => PinUsage.fromJson(p as Map<String, dynamic>))
              .toList() ??
          [],
      sensors:
          (json['sensors'] as List<dynamic>?)
              ?.map((s) => Sensor.fromJson(s as Map<String, dynamic>))
              .toList() ??
          [],
      securityAlerts:
          (json['security_alerts'] as List<dynamic>?)
              ?.map((a) => SecurityAlert.fromJson(a as Map<String, dynamic>))
              .toList() ??
          [],
      mlModels: (json['ml_models'] as List<dynamic>?)
          ?.map((m) => MLModel.fromJson(m as Map<String, dynamic>))
          .toList(),
      codeCpp: json['code_cpp'] as String?,
      codePython: json['code_python'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'node_id': nodeId,
    'mcu_type': mcuType,
    'role': role,
    'component_sheet_ref': componentSheetRef,
    'pins_used': pinsUsed.map((p) => p.toJson()).toList(),
    'sensors': sensors.map((s) => s.toJson()).toList(),
    'security_alerts': securityAlerts.map((a) => a.toJson()).toList(),
    'ml_models': mlModels?.map((m) => m.toJson()).toList(),
    'code_cpp': codeCpp,
    'code_python': codePython,
  };

  // AJOUTÉ : indispensable pour la chaîne d'agents IA (Architecte → Embarqué → Master → UI)
  HardwareNode copyWith({
    String? role,
    List<PinUsage>? pinsUsed,
    List<Sensor>? sensors,
    List<SecurityAlert>? securityAlerts,
    List<MLModel>? mlModels,
    String? codeCpp,
    String? codePython,
  }) {
    return HardwareNode(
      nodeId: nodeId,
      mcuType: mcuType,
      role: role ?? this.role,
      componentSheetRef: componentSheetRef,
      pinsUsed: pinsUsed ?? this.pinsUsed,
      sensors: sensors ?? this.sensors,
      securityAlerts: securityAlerts ?? this.securityAlerts,
      mlModels: mlModels ?? this.mlModels,
      codeCpp: codeCpp ?? this.codeCpp,
      codePython: codePython ?? this.codePython,
    );
  }
}

/// Contrat IA complet (CdC Section 5.3 - Listing 1)
/// CORRIGÉ (Algo D) : sensors/securityAlerts ne sont plus des champs racine —
/// ce sont maintenant des accesseurs agrégés calculés depuis les hardwareNodes.
class IoTContract {
  final String contractVersion;
  final Topology topology;
  final List<HardwareNode> hardwareNodes;
  final Map<String, dynamic>? communication;
  final String? codeCpp;
  final String? codePython;

  IoTContract({
    required this.contractVersion,
    required this.topology,
    required this.hardwareNodes,
    this.communication,
    this.codeCpp,
    this.codePython,
  });

  /// Vue agrégée de tous les capteurs, tous nœuds confondus (lecture seule)
  List<Sensor> get sensors => hardwareNodes.expand((n) => n.sensors).toList();

  /// Vue agrégée de toutes les alertes, tous nœuds confondus (lecture seule)
  List<SecurityAlert> get securityAlerts =>
      hardwareNodes.expand((n) => n.securityAlerts).toList();

  factory IoTContract.fromJson(Map<String, dynamic> json) {
    return IoTContract(
      contractVersion: json['contract_version'] as String,
      topology: Topology.fromJson(json['topology'] as Map<String, dynamic>),
      hardwareNodes: (json['hardware_nodes'] as List<dynamic>)
          .map((n) => HardwareNode.fromJson(n as Map<String, dynamic>))
          .toList(),
      communication: json['communication'] as Map<String, dynamic>?,
      codeCpp: json['code_cpp'] as String?,
      codePython: json['code_python'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'contract_version': contractVersion,
    'topology': topology.toJson(),
    'hardware_nodes': hardwareNodes.map((n) => n.toJson()).toList(),
    'communication': communication,
    'code_cpp': codeCpp,
    'code_python': codePython,
  };

  // AJOUTÉ : pour la chaîne d'agents IA
  IoTContract copyWith({
    List<HardwareNode>? hardwareNodes,
    Map<String, dynamic>? communication,
    String? codeCpp,
    String? codePython,
  }) {
    return IoTContract(
      contractVersion: contractVersion,
      topology: topology,
      hardwareNodes: hardwareNodes ?? this.hardwareNodes,
      communication: communication ?? this.communication,
      codeCpp: codeCpp ?? this.codeCpp,
      codePython: codePython ?? this.codePython,
    );
  }
}
