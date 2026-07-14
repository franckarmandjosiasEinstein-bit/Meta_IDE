================================================================================
SEIA IDE — CODE CORRIGÉ (v3)
================================================================================
Ce fichier consolide l'ensemble du projet lib/ avec les corrections appliquées
sur le code RÉELLEMENT fourni (pas sur les affirmations du rapport d'analyse
v2, qui annonçait certaines corrections non présentes dans le code reçu).

RÉSUMÉ DES CORRECTIONS APPLIQUÉES
----------------------------------

1. lib/utils/svg_parser.dart [CORRIGÉ — bug critique]
   - Matrix4 du cas 'matrix' : la translation (e,f) était placée aux mauvaises
     positions (colonne 0 au lieu de colonne 3). Toutes les broches utilisant
     une transformation SVG matrix() étaient mal positionnées.
   - Ajout du cas 'scale(sx, sy)' manquant dans _parseTransform.

2. lib/models/contract.dart [CORRIGÉ]
   - sensors / security_alerts déplacés au niveau de chaque HardwareNode
     (conforme au Listing 1 du CdC §5.3), au lieu d'être au niveau racine
     d'IoTContract où ils ne correspondaient à rien dans le contrat exemple.
   - Ajout de copyWith() sur HardwareNode et IoTContract (nécessaire pour la
     future chaîne d'agents IA qui enrichit le contrat étape par étape).
   - getPinById() utilise firstWhereOrNull (cohérence + pas de try/catch).

3. lib/models/diagram_models.dart [CORRIGÉ — doublon supprimé]
   - Suppression des classes ComponentDef / ComponentPinDef qui dupliquaient
     (avec une structure différente : Map au lieu de List) celles déjà
     présentes dans contract.dart. Une seule source de vérité maintenant.

4. lib/data/hardware_catalog.dart [CORRIGÉ]
   - _getSvgPath devient public (getSvgAssetPath) : draggable_part.dart n'a
     plus sa propre copie de la table SVG (source unique).
   - Exposition de globalCompatibilityMatrix, nécessaire à la nouvelle
     vérification de compatibilité des broches (voir security_checker.dart).
   - jsonDecode appelé une seule fois au lieu de deux.

5. lib/engine/security_checker.dart [CORRIGÉ — règle centrale manquante]
   - 🆕 _checkCompatibilityMatrix() : c'est LA règle principale du CdC §6.2
     ("le moteur vérifie que le type de la broche source figure dans la
     compatibility_matrix de la broche de destination") et elle était
     totalement absente. Inclut aussi l'alerte sur les broches
     'not_connected' (CdC §6.1).
   - firstWhereOrNull partout au lieu de firstWhere (qui plantait avec un
     StateError si un composant avait disparu entre deux vérifications).
   - _getPinInfo et _getPinInfoSync unifiés en une seule méthode synchrone
     (c'était de la lecture RAM pure, l'async ne servait à rien).
   - Suppression de la règle "I2C SDA/SCL > 2 broches" : elle déclenchait un
     faux positif sur tout bus I2C à plusieurs esclaves, ce qui est le cas
     normal des Topologies B et C du CdC §2.2.

6. lib/state/schematic_state.dart [CORRIGÉ — perf]
   - _checkSecurity() (le DFS de sécurité) ne se relance plus à CHAQUE pixel
     de drag. Un hash de topologie détecte si les connexions ont réellement
     changé ; un simple déplacement visuel ne déclenche plus le calcul.

7. lib/state/committed_state.dart [CORRIGÉ]
   - _getPinUsages() interroge maintenant HardwareCatalog pour le vrai type
     de chaque broche, au lieu de taguer systématiquement 'digital_io'.
   - Détection du master assouplie : priorité à une Raspberry Pi si présente,
     sinon le seul MCU du schéma devient master (gère la Topologie A — PC
     maître direct sur un seul Arduino/ESP32 — que l'ancien code ignorait).
   - Seuls les composants de catégorie 'MCU' sont comptés comme nœuds
     matériels/esclaves (les LED, boutons, buzzers ne le sont plus).
   - toIoTContract() ne passe plus sensors:/securityAlerts: à IoTContract
     (ces champs ont été déplacés dans HardwareNode, voir point 2).

8. lib/widgets/draggable_part.dart [CORRIGÉ — fichier dédupliqué]
   - Le fichier existait deux fois, mot pour mot, dans le projet fourni.
   - La table SVG locale est supprimée ; il interroge maintenant
     HardwareCatalog().getSvgAssetPath() (source unique).

9. lib/widgets/wire_layer.dart [CORRIGÉ]
   - shouldRepaint() ne retourne plus systématiquement `true`. Il compare
     maintenant position/rotation/nombre de composants et connexions pour
     éviter un redessin complet à chaque notification Provider.
   - _getPinAbsolutePositions() utilise firstWhereOrNull au lieu d'un
     `throw Exception()` silencieux si un composant disparaît pendant le
     rendu.

10. lib/widgets/schematic_workspace.dart [CORRIGÉ]
    - Le résultat Future<bool> de submitChanges() n'était jamais lu : si la
      validation échouait (alertes critiques non résolues), rien ne
      s'affichait. Un SnackBar informe maintenant l'utilisateur dans les
      deux cas (succès export / échec validation).

FICHIERS INCHANGÉS (fournis ci-dessous pour un projet complet et prêt à
compiler) : pubspec.yaml, components_catalog.json, main.dart,
security_state.dart, orchestration_state.dart, alert_banner.dart.
Ces fichiers ne présentaient pas de bug nécessitant une correction immédiate ;
les améliorations qui les concernent (taxonomie de pins étendue, bouton de
confirmation d'alerte, navigation multi-vues, module IA) relèvent de sprints
ultérieurs, pas de corrections de bugs.

================================================================================
FILE: pubspec.yaml  [INCHANGÉ]
================================================================================
name: seia_ide
description: >
  SEIA IDE - Environnement de Développement Intégré piloté par IA pour la conception,
  la validation et le déploiement d'architectures IoT & IA Embarquée.
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.11.5 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  flutter_svg: ^2.3.0
  provider: ^6.1.1
  xml: ^6.3.0
  path: ^1.9.1
  collection: ^1.17.0
  cupertino_icons: ^1.0.8
  flutter_libserialport: ^0.6.0
  vector_math: ^2.1.4

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  test: ^1.24.0

flutter:
  uses-material-design: true
  assets:
    - assets/components/
    - assets/contracts/

================================================================================
FILE: assets/components/components_catalog.json  [INCHANGÉ]
================================================================================
{
  "components": [
    {
      "component_id": "wokwi-arduino-uno",
      "category": "MCU",
      "operating_voltage": "5V",
      "max_current_per_pin_mA": 20,
      "source": "Documentation officielle Arduino",
      "pins": [
        {"id": "D2", "type": "digital_io", "label": "D2", "domain": "VDD"},
        {"id": "D3", "type": "digital_io", "label": "D3", "domain": "VDD"},
        {"id": "D4", "type": "digital_io", "label": "D4", "domain": "VDD"},
        {"id": "D5", "type": "digital_io", "label": "D5", "domain": "VDD"},
        {"id": "D6", "type": "digital_io", "label": "D6", "domain": "VDD"},
        {"id": "D7", "type": "digital_io", "label": "D7", "domain": "VDD"},
        {"id": "D8", "type": "digital_io", "label": "D8", "domain": "VDD"},
        {"id": "D9", "type": "digital_io", "label": "D9", "domain": "VDD"},
        {"id": "D10", "type": "digital_io", "label": "D10", "domain": "VDD"},
        {"id": "D11", "type": "digital_io", "label": "D11", "domain": "VDD"},
        {"id": "D12", "type": "digital_io", "label": "D12", "domain": "VDD"},
        {"id": "D13", "type": "digital_io", "label": "D13", "domain": "VDD"},
        {"id": "A0", "type": "analog_in", "label": "A0", "domain": "VDDA"},
        {"id": "A1", "type": "analog_in", "label": "A1", "domain": "VDDA"},
        {"id": "A2", "type": "analog_in", "label": "A2", "domain": "VDDA"},
        {"id": "A3", "type": "analog_in", "label": "A3", "domain": "VDDA"},
        {"id": "A4", "type": "i2c_sda", "label": "A4/SDA", "domain": "VDD"},
        {"id": "A5", "type": "i2c_scl", "label": "A5/SCL", "domain": "VDD"},
        {"id": "5V", "type": "power_5v", "label": "5V", "domain": "VDD"},
        {"id": "3V3", "type": "power_3v3", "label": "3.3V", "domain": "VDD"},
        {"id": "GND.1", "type": "gnd", "label": "GND", "domain": "VDD"},
        {"id": "GND.2", "type": "gnd", "label": "GND", "domain": "VDD"},
        {"id": "GND.3", "type": "gnd", "label": "GND", "domain": "VDD"},
        {"id": "VIN", "type": "power_5v", "label": "VIN", "domain": "VIN"}
      ],
      "compatibility_matrix": {
        "gnd": ["gnd"],
        "power_5v": ["power_5v"],
        "power_3v3": ["power_3v3"],
        "i2c_sda": ["i2c_sda"],
        "i2c_scl": ["i2c_scl"],
        "uart_tx": ["uart_rx"],
        "uart_rx": ["uart_tx"],
        "digital_io": ["digital_io", "analog_in", "pwm_out"],
        "analog_in": ["digital_io", "analog_in"]
      }
    },
    {
      "component_id": "wokwi-led",
      "category": "Output",
      "operating_voltage": "5V",
      "source": "Wokwi",
      "pins": [
        {"id": "A", "type": "digital_io", "label": "Anode (+)", "domain": "VDD"},
        {"id": "C", "type": "gnd", "label": "Cathode (-)", "domain": "VDD"}
      ],
      "compatibility_matrix": {}
    },
    {
      "component_id": "wokwi-resistor",
      "category": "Passive",
      "source": "Wokwi",
      "pins": [
        {"id": "1", "type": "passive", "label": "Borne 1", "domain": null},
        {"id": "2", "type": "passive", "label": "Borne 2", "domain": null}
      ],
      "compatibility_matrix": {}
    },
    {
      "component_id": "wokwi-buzzer",
      "category": "Output",
      "operating_voltage": "5V",
      "source": "Wokwi",
      "pins": [
        {"id": "1", "type": "gnd", "label": "Négatif", "domain": "VDD"},
        {"id": "2", "type": "digital_io", "label": "Positif", "domain": "VDD"}
      ],
      "compatibility_matrix": {}
    },
    {
      "component_id": "wokwi-pushbutton",
      "category": "Input",
      "source": "Wokwi",
      "pins": [
        {"id": "1.l", "type": "passive", "label": "Contact 1 gauche", "domain": null},
        {"id": "1.r", "type": "passive", "label": "Contact 1 droit", "domain": null},
        {"id": "2.l", "type": "passive", "label": "Contact 2 gauche", "domain": null},
        {"id": "2.r", "type": "passive", "label": "Contact 2 droit", "domain": null}
      ],
      "compatibility_matrix": {}
    }
  ],
  "compatibility_matrix": {
    "gnd": ["gnd"],
    "power_5v": ["power_5v"],
    "power_3v3": ["power_3v3"],
    "i2c_sda": ["i2c_sda"],
    "i2c_scl": ["i2c_scl"],
    "uart_tx": ["uart_rx"],
    "uart_rx": ["uart_tx"],
    "digital_io": ["digital_io", "analog_in", "pwm_out"],
    "analog_in": ["digital_io", "analog_in"],
    "passive": ["digital_io", "power_5v", "power_3v3", "gnd"]
  }
}

================================================================================
FILE: lib/models/contract.dart  [CORRIGÉ — Algo D + firstWhereOrNull + copyWith]
================================================================================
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

================================================================================
FILE: lib/models/diagram_models.dart  [CORRIGÉ — doublon ComponentDef supprimé]
================================================================================
import 'package:flutter/widgets.dart';

/// Modèle d'un composant dans le schéma (compatible JSON Wokwi)
class DiagramPart {
  final String id;
  final String type;
  double top;
  double left;
  double rotate;
  final Map<String, dynamic> attrs;

  DiagramPart({
    required this.id,
    required this.type,
    required this.top,
    required this.left,
    this.rotate = 0.0,
    this.attrs = const {},
  });

  factory DiagramPart.fromJson(Map<String, dynamic> json) {
    return DiagramPart(
      id: json['id'] as String,
      type: json['type'] as String,
      top: (json['top'] as num).toDouble(),
      left: (json['left'] as num).toDouble(),
      rotate: (json['rotate'] as num?)?.toDouble() ?? 0.0,
      attrs: json['attrs'] != null
          ? Map<String, dynamic>.from(json['attrs'] as Map)
          : {},
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'top': top,
    'left': left,
    'rotate': rotate,
    'attrs': attrs,
  };
}

/// Modèle d'une connexion (format Wokwi: ["partId:pinName", "partId:pinName", "color"])
class DiagramConnection {
  final String fromPartId;
  final String fromPinName;
  final String toPartId;
  final String toPinName;
  final String color;
  final List<String>? routing;

  DiagramConnection({
    required this.fromPartId,
    required this.fromPinName,
    required this.toPartId,
    required this.toPinName,
    this.color = 'blue',
    this.routing,
  });

  factory DiagramConnection.fromJson(List<dynamic> json) {
    final from = (json[0] as String).split(':');
    final to = (json[1] as String).split(':');
    return DiagramConnection(
      fromPartId: from[0],
      fromPinName: from[1],
      toPartId: to[0],
      toPinName: to[1],
      color: json.length > 2 ? json[2] as String : 'blue',
      routing: json.length > 3 ? (json[3] as List).cast<String>() : null,
    );
  }

  List<String> toWokwiFormat() => [
    '$fromPartId:$fromPinName',
    '$toPartId:$toPinName',
    color,
    if (routing != null) ...routing!,
  ];
}

/// Position d'une broche (coordonnées géométriques)
class PinPosition {
  final String id;
  final String label;
  final String type;
  final double x;
  final double y;

  const PinPosition({
    required this.id,
    required this.label,
    required this.type,
    required this.x,
    required this.y,
  });
}

/// Données d'un composant (taille + broches)
class ComponentPinData {
  final String componentId;
  final Size size;
  final Offset viewBoxOrigin;
  final Map<String, PinPosition> pins;

  const ComponentPinData({
    required this.componentId,
    required this.size,
    this.viewBoxOrigin = Offset.zero,
    required this.pins,
  });
}

/// Base de données des positions des broches (chargée dynamiquement)
class ComponentPinDatabase {
  static final Map<String, ComponentPinData> data = {};

  static ComponentPinData? get(String componentId) => data[componentId];
}

================================================================================
FILE: lib/data/hardware_catalog.dart  [CORRIGÉ — SVG centralisée + matrice globale exposée]
================================================================================
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import '../utils/svg_parser.dart';
import '../models/contract.dart' as contract;
import '../models/diagram_models.dart' as diagram_models;

/// Singleton : Charge tous les composants en RAM au démarrage.
class HardwareCatalog {
  static final HardwareCatalog _instance = HardwareCatalog._internal();
  factory HardwareCatalog() => _instance;
  HardwareCatalog._internal();

  final Map<String, contract.ComponentDef> _componentDefCache = {};
  Map<String, List<String>> _globalMatrix = {};
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final data = await rootBundle.loadString(
        'assets/components/components_catalog.json',
      );
      final decoded = jsonDecode(data);
      final catalogJson = contract.ComponentCatalog.fromJson({
        'components': decoded['components'],
        'compatibility_matrix': decoded['compatibility_matrix'] ?? {},
      });

      _globalMatrix = catalogJson.globalCompatibilityMatrix;

      for (final component in catalogJson.components) {
        _componentDefCache[component.componentId] = component;

        final svgPath = getSvgAssetPath(component.componentId);
        try {
          final svgContent = await rootBundle.loadString(svgPath);
          final pinDataGeom = await SvgParser.parse(
            svgContent,
            component.componentId,
          );
          final updatedPins = <String, diagram_models.PinPosition>{};
          for (final pinEntry in pinDataGeom.pins.entries) {
            final pinDef = component.getPinById(pinEntry.key);
            updatedPins[pinEntry.key] = diagram_models.PinPosition(
              id: pinEntry.value.id,
              label: pinEntry.value.label,
              type: pinDef?.type ?? pinEntry.value.type, // Priorité au JSON
              x: pinEntry.value.x,
              y: pinEntry.value.y,
            );
          }
          diagram_models.ComponentPinDatabase.data[component.componentId] =
              diagram_models.ComponentPinData(
                componentId: component.componentId,
                size: pinDataGeom.size,
                viewBoxOrigin: pinDataGeom.viewBoxOrigin,
                pins: updatedPins,
              );
        } catch (e) {
          debugPrint('⚠️ Erreur SVG pour ${component.componentId}: $e');
        }
      }
      debugPrint('✅ HardwareCatalog initialisé et mis en cache.');
    } catch (e) {
      debugPrint('⚠️ Erreur fatale de chargement du catalogue: $e');
    }
  }

  contract.ComponentDef? getComponentDef(String componentId) =>
      _componentDefCache[componentId];

  /// Matrice de compatibilité globale (fallback pour les composants sans
  /// matrice locale propre — utilisée par security_checker.dart).
  Map<String, List<String>> get globalCompatibilityMatrix => _globalMatrix;

  /// CORRIGÉ : rendu PUBLIC — source unique pour tout le projet (avant :
  /// duplication entre ici et draggable_part.dart).
  String getSvgAssetPath(String componentId) {
    final svgMap = {
      'wokwi-arduino-nano': 'Arduino_nano.svg',
      'wokwi-arduino-uno': 'Arduino_uno_R3.svg',
      'wokwi-esp32-devkit-v1': 'Esp32_Devkit_1.svg',
      'raspberry_pi_4': 'Raspberry_pi_4.svg',
      'wokwi-led': 'LED.svg',
      'wokwi-resistor': 'Resistor.svg',
      'wokwi-pushbutton': 'push_button.svg',
      'wokwi-buzzer': 'Buzzer.svg',
      'wokwi-dht22': 'DHT22.svg',
      'wokwi-lcd1602': 'LCD1602_I2C.svg',
      'wokwi-ldr': 'LDR.svg',
      'wokwi-potentio': 'potentio.svg',
      'wokwi-relay': 'Relay.svg',
    };
    final fileName =
        svgMap[componentId] ?? '${componentId.replaceAll('-', '_')}.svg';
    return 'assets/components/$fileName';
  }
}

================================================================================
FILE: lib/engine/security_checker.dart  [CORRIGÉ — règle compatibility_matrix ajoutée]
================================================================================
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
                    'Net $netIndex: Court-circuit detecte dans le domaine $powerDomain (alimentation + masse) !',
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
                'Net $netIndex: Conflit de tension dans le domaine $domain (5V + 3.3V). Convertisseur de niveau requis.',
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
          message: 'Net $netIndex: $txCount broches TX connectees ensemble. Il faut TX vers RX.',
        ),
      );
    }
    if (rxCount >= 2) {
      alerts.add(
        SecurityAlert(
          severity: 'critical',
          code: 'UART_COLLISION',
          message: 'Net $netIndex: $rxCount broches RX connectees ensemble. Il faut TX vers RX.',
        ),
      );
    }
    // SUPPRIMEE : règle I2C SDA>2/SCL>2 — faux positif sur bus I2C
    // multi-esclaves légitime (Topologies B et C du CdC §2.2).
  }

  // CORRIGÉ : une seule méthode, synchrone, avec firstWhereOrNull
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

  /// Règle centrale du CdC §6.2 : pour chaque connexion, vérifie que le type
  /// de la broche source figure dans la compatibility_matrix de la broche de
  /// destination (avec repli sur la matrice globale si le composant n'a pas
  /// sa propre matrice). Inclut l'alerte sur les broches 'not_connected'
  /// (CdC §6.1). Complexité : O(|connections|).
  List<SecurityAlert> _checkCompatibilityMatrix() {
    final alerts = <SecurityAlert>[];

    for (final conn in connections) {
      final fromKey = '${conn.fromPartId}:${conn.fromPinName}';
      final toKey = '${conn.toPartId}:${conn.toPinName}';

      final fromInfo = _getPinInfo(fromKey);
      final toInfo = _getPinInfo(toKey);
      if (fromInfo == null || toInfo == null) continue;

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

      final fromPart = parts.firstWhereOrNull((p) => p.id == conn.fromPartId);
      final fromDef =
          fromPart != null ? hardwareCatalog.getComponentDef(fromPart.type) : null;

      final matrix = (fromDef?.compatibilityMatrix.isNotEmpty == true)
          ? fromDef!.compatibilityMatrix
          : hardwareCatalog.globalCompatibilityMatrix;

      final allowed = matrix[fromInfo.type];
      if (allowed == null || allowed.isEmpty) continue;

      if (!allowed.contains(toInfo.type)) {
        alerts.add(
          SecurityAlert(
            severity: 'critical',
            code: 'PIN_TYPE_INCOMPATIBLE',
            message:
                'Connexion incompatible : ${conn.fromPartId}.${conn.fromPinName} '
                '(type: ${fromInfo.type}) vers ${conn.toPartId}.${conn.toPinName} '
                '(type: ${toInfo.type}). Types autorises depuis ${fromInfo.type} : '
                '${allowed.join(", ")}.',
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

      // Les MCU sont alimentés par USB/Jack : pas de vérification d'alimentation pour eux.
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
                  'Composant ${part.id} (${part.type}): Aucune connexion d alimentation pour le domaine $domain.',
            ),
          );
        }
      }

      final gndPins = componentDef.pins.where((p) => p.type == 'gnd').toList();
      if (gndPins.isNotEmpty && !_hasGroundConnection(part.id)) {
        alerts.add(
          SecurityAlert(
            severity: 'warning',
            code: 'NO_GROUND',
            message:
                'Composant ${part.id} (${part.type}): Aucune connexion de masse detectee.',
          ),
        );
      }
    }

    return alerts;
  }

  bool _hasPowerConnection(String partId) {
    return connections.any((conn) {
      if (conn.fromPartId != partId && conn.toPartId != partId) return false;
      final pinName = conn.fromPartId == partId ? conn.fromPinName : conn.toPinName;
      final pinInfo = _getPinInfo('$partId:$pinName');
      return pinInfo?.type.startsWith('power_') == true;
    });
  }

  bool _hasDomainPowerConnection(String partId, String? domain) {
    if (domain == null) return _hasPowerConnection(partId);

    return connections.any((conn) {
      if (conn.fromPartId != partId && conn.toPartId != partId) return false;
      final pinName = conn.fromPartId == partId ? conn.fromPinName : conn.toPinName;
      final pinInfo = _getPinInfo('$partId:$pinName');
      return pinInfo?.type.startsWith('power_') == true && pinInfo?.domain == domain;
    });
  }

  bool _hasGroundConnection(String partId) {
    return connections.any((conn) {
      if (conn.fromPartId != partId && conn.toPartId != partId) return false;
      final pinName = conn.fromPartId == partId ? conn.fromPinName : conn.toPinName;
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
              'Topologie: Le noeud maitre ${contract!.topology.masterNode} n a aucun esclave.',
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
                'Contrat: Le noeud ${node.nodeId} est declare mais n existe pas dans le schema.',
          ),
        );
      }
    }

    return alerts;
  }
}

================================================================================
FILE: lib/utils/svg_parser.dart  [CORRIGÉ — bug Matrix4 critique]
================================================================================
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:xml/xml.dart' as xml;
import 'package:flutter/widgets.dart';
import 'dart:math';
import 'package:vector_math/vector_math.dart' as vm;
import '../models/diagram_models.dart';

class SvgParser {
  static Future<ComponentPinData> parse(
    String svgContent,
    String componentId,
  ) async {
    return compute(_parseSvgSync, {
      'svg': svgContent,
      'componentId': componentId,
    });
  }

  static ComponentPinData _parseSvgSync(Map<String, dynamic> params) {
    final svgContent = params['svg'] as String;
    final componentId = params['componentId'] as String;
    final document = xml.XmlDocument.parse(svgContent);
    final root = document.rootElement;

    final viewBox =
        root.getAttribute('viewBox')?.split(RegExp(r'\s+')) ??
        ['0', '0', '0', '0'];
    final width = double.tryParse(viewBox.length > 2 ? viewBox[2] : '0') ?? 0;
    final height = double.tryParse(viewBox.length > 3 ? viewBox[3] : '0') ?? 0;
    final viewBoxX =
        double.tryParse(viewBox.isNotEmpty ? viewBox[0] : '0') ?? 0;
    final viewBoxY =
        double.tryParse(viewBox.length > 1 ? viewBox[1] : '0') ?? 0;

    final pins = <String, PinPosition>{};
    _extractPinPositionsRecursive(root, vm.Matrix4.identity(), pins);

    return ComponentPinData(
      componentId: componentId,
      size: Size(width, height),
      viewBoxOrigin: Offset(viewBoxX, viewBoxY),
      pins: pins,
    );
  }

  static void _extractPinPositionsRecursive(
    xml.XmlElement element,
    vm.Matrix4 currentTransform,
    Map<String, PinPosition> pins,
  ) {
    final elementTransform = _parseTransform(
      element.getAttribute('transform') ?? '',
    );
    final totalTransform = currentTransform.clone()..multiply(elementTransform);

    final id = element.getAttribute('id');
    if (id != null &&
        id.isNotEmpty &&
        id != 'pcb' &&
        !id.startsWith('pins_') &&
        id != 'mounting-holes') {
      Offset? pinCenter = _getCenterOf(element);

      if (pinCenter == null) {
        for (final child in element.descendantElements) {
          if (child.name.local == 'use' || child.name.local == 'circle') {
            pinCenter = _getCenterOf(child);
            if (pinCenter != null) break;
          }
        }
        if (pinCenter == null) {
          for (final child in element.descendantElements) {
            pinCenter = _getCenterOf(child);
            if (pinCenter != null) break;
          }
        }
      }

      if (pinCenter != null) {
        final transformedPoint = _applyMatrix4(pinCenter, totalTransform);
        pins[id] = PinPosition(
          id: id,
          label: element.getAttribute('data-label') ?? id,
          type: 'unknown',
          x: transformedPoint.dx,
          y: transformedPoint.dy,
        );
      }
    }

    for (final child in element.children) {
      if (child is xml.XmlElement) {
        _extractPinPositionsRecursive(child, totalTransform, pins);
      }
    }
  }

  static Offset? _getCenterOf(xml.XmlElement element) {
    final name = element.name.local;
    if (name == 'circle') {
      final cx = double.tryParse(element.getAttribute('cx') ?? '0') ?? 0;
      final cy = double.tryParse(element.getAttribute('cy') ?? '0') ?? 0;
      return Offset(cx, cy);
    } else if (name == 'use') {
      final x = double.tryParse(element.getAttribute('x') ?? '0') ?? 0;
      final y = double.tryParse(element.getAttribute('y') ?? '0') ?? 0;
      return Offset(x, y);
    } else if (name == 'rect') {
      final x = double.tryParse(element.getAttribute('x') ?? '0') ?? 0;
      final y = double.tryParse(element.getAttribute('y') ?? '0') ?? 0;
      final w = double.tryParse(element.getAttribute('width') ?? '0') ?? 0;
      final h = double.tryParse(element.getAttribute('height') ?? '0') ?? 0;
      return Offset(x + w / 2, y + h / 2);
    }
    return null;
  }

  // CORRIGÉ : construction Matrix4 colonne-majeur correcte.
  // SVG matrix(a,b,c,d,e,f) -> x'=ax+cy+e, y'=bx+dy+f
  // vector_math (colonne-majeur) : col0=[a,b,0,0] col1=[c,d,0,0]
  //                                 col2=[0,0,1,0] col3=[e,f,0,1]
  static vm.Matrix4 _parseTransform(String transform) {
    if (transform.isEmpty) return vm.Matrix4.identity();
    final matrix = vm.Matrix4.identity();
    final matches = RegExp(r'([a-zA-Z]+)\s*\(([^)]*)\)').allMatches(transform);
    for (final match in matches) {
      final cmd = match.group(1)!;
      final args = match
          .group(2)!
          .split(RegExp(r'\s*,\s*|\s+'))
          .map((s) => double.tryParse(s) ?? 0.0)
          .toList();
      switch (cmd) {
        case 'matrix':
          if (args.length == 6) {
            matrix.multiply(
              vm.Matrix4(
                args[0], args[1], 0.0, 0.0, // col0 : a, b
                args[2], args[3], 0.0, 0.0, // col1 : c, d
                0.0, 0.0, 1.0, 0.0, // col2
                args[4], args[5], 0.0, 1.0, // col3 : e (tx), f (ty)
              ),
            );
          }
          break;
        case 'translate':
          if (args.isNotEmpty) {
            matrix.multiply(
              vm.Matrix4.translationValues(
                args[0],
                args.length > 1 ? args[1] : 0.0,
                0.0,
              ),
            );
          }
          break;
        case 'rotate':
          if (args.isNotEmpty) matrix.rotateZ(args[0] * (pi / 180));
          break;
        case 'scale': // AJOUTÉ : cas manquant
          if (args.isNotEmpty) {
            final sx = args[0];
            final sy = args.length > 1 ? args[1] : sx;
            matrix.multiply(vm.Matrix4.diagonal3Values(sx, sy, 1.0));
          }
          break;
      }
    }
    return matrix;
  }

  static Offset _applyMatrix4(Offset point, vm.Matrix4 matrix) {
    final vector = vm.Vector4(point.dx, point.dy, 0, 1);
    final transformed = matrix * vector;
    return Offset(transformed.x, transformed.y);
  }
}

================================================================================
FILE: lib/state/schematic_state.dart  [CORRIGÉ — vérif. sécurité sélective]
================================================================================
import 'package:flutter/material.dart';
import '../models/diagram_models.dart';
import '../models/contract.dart';
import '../engine/security_checker.dart';
import '../data/hardware_catalog.dart';

/// État du schéma (Intent State - ce que l'utilisateur dessine)
class SchematicState extends ChangeNotifier {
  List<DiagramPart> _parts = [];
  List<DiagramConnection> _connections = [];
  List<SecurityAlert> _alerts = [];
  IoTContract? _contract;
  final HardwareCatalog _hardwareCatalog = HardwareCatalog();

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

    _checkSecurity();
    notifyListeners();
  }

  void loadIoTContract(IoTContract contract) {
    _contract = contract;
    _checkSecurity();
    notifyListeners();
  }

  // CORRIGÉ : plus de _checkSecurity() ici — un déplacement visuel ne
  // change pas la topologie électrique (évite un DFS à chaque pixel de drag).
  void updatePartPosition(String id, double newLeft, double newTop) {
    final index = _parts.indexWhere((p) => p.id == id);
    if (index != -1) {
      _parts[index].left = newLeft;
      _parts[index].top = newTop;
      notifyListeners();
    }
  }

  void updatePartRotation(String id, double newRotate) {
    final index = _parts.indexWhere((p) => p.id == id);
    if (index != -1) {
      _parts[index].rotate = newRotate % 360;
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
    _maybeCheckSecurity();
    notifyListeners();
  }

  void removePart(String id) {
    final index = _parts.indexWhere((p) => p.id == id);
    if (index != -1) {
      _parts.removeAt(index);
      _connections.removeWhere((c) => c.fromPartId == id || c.toPartId == id);
      _maybeCheckSecurity();
      notifyListeners();
    }
  }

  /// Hash simple et stable de la topologie (ordre-indépendant)
  String _computeTopologyHash() {
    final sorted = List.of(_connections)
      ..sort((a, b) =>
          '${a.fromPartId}:${a.fromPinName}-${a.toPartId}:${a.toPinName}'
              .compareTo(
                  '${b.fromPartId}:${b.fromPinName}-${b.toPartId}:${b.toPinName}'));
    return sorted
        .map((c) => '${c.fromPartId}:${c.fromPinName}|${c.toPartId}:${c.toPinName}')
        .join(',');
  }

  /// Ne relance le DFS de sécurité que si la topologie a réellement changé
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

================================================================================
FILE: lib/state/committed_state.dart  [CORRIGÉ — types de broches + détection master]
================================================================================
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

================================================================================
FILE: lib/state/security_state.dart  [INCHANGÉ]
================================================================================
import 'package:flutter/material.dart';
import '../models/contract.dart';

/// État de sécurité (comme systemd pour la validation)
class SecurityState extends ChangeNotifier {
  List<SecurityAlert> _alerts = [];
  bool _isValid = true;

  List<SecurityAlert> get alerts => List.unmodifiable(_alerts);
  bool get isValid => _isValid;

  /// Met à jour les alertes
  void updateAlerts(List<SecurityAlert> newAlerts) {
    _alerts = newAlerts;
    _isValid = !_alerts.any((a) => a.severity == 'critical');
    notifyListeners();
  }

  /// Ajoute une alerte
  void addAlert(SecurityAlert alert) {
    _alerts.add(alert);
    _isValid = !_alerts.any((a) => a.severity == 'critical');
    notifyListeners();
  }

  /// Supprime une alerte
  void removeAlert(SecurityAlert alert) {
    _alerts.remove(alert);
    _isValid = !_alerts.any((a) => a.severity == 'critical');
    notifyListeners();
  }

  /// Vérifie si le schéma est valide pour la compilation
  bool canCompile() => _isValid;

  /// Récupère les alertes critiques
  List<SecurityAlert> get criticalAlerts =>
      _alerts.where((a) => a.severity == 'critical').toList();

  /// Récupère les alertes par code
  List<SecurityAlert> getAlertsByCode(String code) =>
      _alerts.where((a) => a.code == code).toList();
}

================================================================================
FILE: lib/state/orchestration_state.dart  [INCHANGÉ]
================================================================================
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

================================================================================
FILE: lib/widgets/draggable_part.dart  [CORRIGÉ — fichier dédupliqué + SVG centralisée]
================================================================================
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:math' as math;
import '../models/diagram_models.dart';
import '../state/schematic_state.dart';
import '../data/hardware_catalog.dart';

class DraggablePart extends StatefulWidget {
  final DiagramPart part;
  final SchematicState schematicState;
  final double unitScale;

  const DraggablePart({
    super.key,
    required this.part,
    required this.schematicState,
    this.unitScale = 6.0,
  });

  @override
  State<DraggablePart> createState() => _DraggablePartState();
}

class _DraggablePartState extends State<DraggablePart> {
  late Offset _dragStart;
  late Offset _initialPosition;

  @override
  Widget build(BuildContext context) {
    final pinData = ComponentPinDatabase.get(widget.part.type);
    if (pinData == null) return const SizedBox.shrink();

    final renderWidth = pinData.size.width * widget.unitScale;
    final renderHeight = pinData.size.height * widget.unitScale;

    return Positioned(
      left: widget.part.left,
      top: widget.part.top,
      child: RepaintBoundary(
        child: GestureDetector(
          onPanStart: (details) {
            _dragStart = details.localPosition;
            _initialPosition = Offset(widget.part.left, widget.part.top);
            widget.schematicState.setDraggedPart(widget.part.id);
          },
          onPanUpdate: (details) {
            final newLeft =
                _initialPosition.dx + details.localPosition.dx - _dragStart.dx;
            final newTop =
                _initialPosition.dy + details.localPosition.dy - _dragStart.dy;

            widget.schematicState.updatePartPosition(
              widget.part.id,
              newLeft,
              newTop,
            );
          },
          onPanEnd: (details) {
            widget.schematicState.setDraggedPart(null);
          },
          onDoubleTap: () {
            widget.schematicState.updatePartRotation(
              widget.part.id,
              (widget.part.rotate + 90) % 360,
            );
          },
          child: Transform.rotate(
            angle: widget.part.rotate * (math.pi / 180),
            child: SizedBox(
              width: renderWidth,
              height: renderHeight,
              child: _buildSvg(widget.part.type),
            ),
          ),
        ),
      ),
    );
  }

  // CORRIGÉ : plus de table SVG locale, source unique via HardwareCatalog.
  Widget _buildSvg(String type) {
    final svgPath = HardwareCatalog().getSvgAssetPath(type);
    return SvgPicture.asset(
      svgPath,
      fit: BoxFit.fill,
      placeholderBuilder: (_) => Container(color: Colors.grey[200]),
    );
  }
}

================================================================================
FILE: lib/widgets/wire_layer.dart  [CORRIGÉ — shouldRepaint intelligent]
================================================================================
import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import 'dart:math' as math;
import '../models/diagram_models.dart';
import '../state/schematic_state.dart';

class WireLayer extends StatelessWidget {
  final SchematicState schematicState;
  final double unitScale;

  const WireLayer({
    super.key,
    required this.schematicState,
    this.unitScale = 6.0,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WirePainter(
        schematicState: schematicState,
        unitScale: unitScale,
      ),
      size: Size.infinite,
    );
  }
}

class _WirePainter extends CustomPainter {
  final SchematicState schematicState;
  final double unitScale;

  _WirePainter({required this.schematicState, required this.unitScale});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final draggedId = schematicState.draggedPartId;

    for (var i = 0; i < schematicState.connections.length; i++) {
      final conn = schematicState.connections[i];
      final points = _getPinAbsolutePositions(conn);

      if (points == null) continue;

      final isDragging =
          conn.fromPartId == draggedId || conn.toPartId == draggedId;
      paint.color = _parseColor(conn.color).withOpacity(isDragging ? 0.4 : 1.0);

      List<Offset> pathPoints;

      if (isDragging) {
        pathPoints = [points.start, points.end];
      } else if (conn.routing != null && conn.routing!.isNotEmpty) {
        pathPoints = _parseWokwiRouting(
          points.start,
          points.end,
          conn.routing!,
        );
      } else {
        pathPoints = _calculateOrthogonalPath(points.start, points.end, i);
      }

      final path = Path()..moveTo(pathPoints.first.dx, pathPoints.first.dy);
      for (var j = 1; j < pathPoints.length; j++) {
        path.lineTo(pathPoints[j].dx, pathPoints[j].dy);
      }
      canvas.drawPath(path, paint);

      final dotPaint = Paint()
        ..color = paint.color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(points.start, 3.5, dotPaint);
      canvas.drawCircle(points.end, 3.5, dotPaint);

      _drawPinLabel(canvas, points.start, conn.fromPinName, paint.color);
      _drawPinLabel(canvas, points.end, conn.toPinName, paint.color);
    }
  }

  List<Offset> _parseWokwiRouting(
    Offset start,
    Offset end,
    List<String> routing,
  ) {
    List<Offset> path = [start];
    Offset current = start;

    for (int i = 0; i < routing.length; i++) {
      String step = routing[i];

      if (step == '*') {
        if (i + 1 < routing.length) {
          String nextStep = routing[i + 1];
          if (nextStep.startsWith('h')) {
            current = Offset(current.dx, end.dy);
          } else if (nextStep.startsWith('v')) {
            current = Offset(end.dx, current.dy);
          }
        } else {
          current = Offset(end.dx, current.dy);
          path.add(current);
          current = end;
        }
        path.add(current);
      } else if (step.startsWith('v')) {
        double val = (double.tryParse(step.substring(1)) ?? 0) * unitScale;
        current = Offset(current.dx, current.dy + val);
        path.add(current);
      } else if (step.startsWith('h')) {
        double val = (double.tryParse(step.substring(1)) ?? 0) * unitScale;
        current = Offset(current.dx + val, current.dy);
        path.add(current);
      }
    }

    if ((current.dx - end.dx).abs() > 1.0 &&
        (current.dy - end.dy).abs() > 1.0) {
      path.add(Offset(end.dx, current.dy));
    }

    path.add(end);
    return path;
  }

  List<Offset> _calculateOrthogonalPath(Offset start, Offset end, int index) {
    final double laneOffset = (index % 8) * 6.0 - 20.0;
    final double dx = (end.dx - start.dx).abs();
    final double dy = (end.dy - start.dy).abs();

    if (dx > dy) {
      final double midX = start.dx + (end.dx - start.dx) / 2 + laneOffset;
      return [start, Offset(midX, start.dy), Offset(midX, end.dy), end];
    } else {
      final double midY = start.dy + (end.dy - start.dy) / 2 + laneOffset;
      return [start, Offset(start.dx, midY), Offset(end.dx, midY), end];
    }
  }

  // CORRIGÉ : firstWhereOrNull → retourne null proprement, plus de throw
  _ConnectionPoints? _getPinAbsolutePositions(DiagramConnection conn) {
    final fromPart =
        schematicState.parts.firstWhereOrNull((p) => p.id == conn.fromPartId);
    final toPart =
        schematicState.parts.firstWhereOrNull((p) => p.id == conn.toPartId);
    if (fromPart == null || toPart == null) return null;

    final fromPinData = ComponentPinDatabase.get(fromPart.type);
    final toPinData = ComponentPinDatabase.get(toPart.type);

    if (fromPinData == null || toPinData == null) return null;

    final fromPin = fromPinData.pins[conn.fromPinName];
    final toPin = toPinData.pins[conn.toPinName];

    if (fromPin == null || toPin == null) return null;

    final fromPoint = Offset(
      fromPart.left + (fromPin.x - fromPinData.viewBoxOrigin.dx) * unitScale,
      fromPart.top + (fromPin.y - fromPinData.viewBoxOrigin.dy) * unitScale,
    );

    final toPoint = Offset(
      toPart.left + (toPin.x - toPinData.viewBoxOrigin.dx) * unitScale,
      toPart.top + (toPin.y - toPinData.viewBoxOrigin.dy) * unitScale,
    );

    final fromCenter = Offset(
      fromPart.left + fromPinData.size.width * unitScale / 2,
      fromPart.top + fromPinData.size.height * unitScale / 2,
    );
    final toCenter = Offset(
      toPart.left + toPinData.size.width * unitScale / 2,
      toPart.top + toPinData.size.height * unitScale / 2,
    );

    return _ConnectionPoints(
      start: _rotatePoint(fromPoint, fromCenter, fromPart.rotate),
      end: _rotatePoint(toPoint, toCenter, toPart.rotate),
    );
  }

  Offset _rotatePoint(Offset point, Offset center, double degrees) {
    final radians = degrees * (math.pi / 180);
    final cos = math.cos(radians);
    final sin = math.sin(radians);
    final dx = point.dx - center.dx;
    final dy = point.dy - center.dy;
    return Offset(
      center.dx + dx * cos - dy * sin,
      center.dy + dx * sin + dy * cos,
    );
  }

  void _drawPinLabel(Canvas canvas, Offset position, String text, Color color) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white,
          fontSize: 10.0,
          fontWeight: FontWeight.bold,
          backgroundColor: color.withAlpha(200),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, position + const Offset(6, -12));
  }

  Color _parseColor(String color) {
    switch (color.toLowerCase()) {
      case 'black':
        return Colors.black;
      case 'red':
        return Colors.red;
      case 'green':
        return Colors.green;
      case 'blue':
        return Colors.blue;
      case 'gold':
        return const Color(0xFFFFD700);
      case 'orange':
        return Colors.orange;
      case 'yellow':
        return Colors.yellow;
      case 'cyan':
        return Colors.cyan;
      case 'purple':
        return Colors.purple;
      default:
        return Colors.blue;
    }
  }

  // CORRIGÉ : shouldRepaint intelligent au lieu de `true` systématique
  @override
  bool shouldRepaint(covariant _WirePainter oldDelegate) {
    final s = schematicState, o = oldDelegate.schematicState;

    if (s.draggedPartId != o.draggedPartId) return true;
    if (s.connections.length != o.connections.length) return true;
    if (s.parts.length != o.parts.length) return true;

    for (var i = 0; i < s.parts.length; i++) {
      final a = s.parts[i], b = o.parts[i];
      if (a.id != b.id) return true;
      if (a.left != b.left || a.top != b.top) return true;
      if (a.rotate != b.rotate) return true;
    }

    for (var i = 0; i < s.connections.length; i++) {
      final a = s.connections[i], b = o.connections[i];
      if (a.color != b.color) return true;
    }

    return false;
  }
}

class _ConnectionPoints {
  final Offset start;
  final Offset end;
  _ConnectionPoints({required this.start, required this.end});
}

================================================================================
FILE: lib/widgets/alert_banner.dart  [INCHANGÉ]
================================================================================
import 'package:flutter/material.dart';
import '../models/contract.dart';

/// Bannière d'alertes de sécurité (comme dmesg sous Linux)
class AlertBanner extends StatelessWidget {
  final List<SecurityAlert> alerts;

  const AlertBanner({super.key, required this.alerts});

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) {
      return const SizedBox.shrink();
    }

    final criticalAlerts = alerts
        .where((a) => a.severity == 'critical')
        .toList();
    final hasCritical = criticalAlerts.isNotEmpty;

    return Container(
      margin: const EdgeInsets.all(8.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: hasCritical ? Colors.red[50] : Colors.amber[50],
        border: Border.all(
          color: hasCritical ? Colors.red : Colors.amber,
          width: 2.0,
        ),
        borderRadius: BorderRadius.circular(8.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4.0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            hasCritical
                ? '⚠️  ${criticalAlerts.length} ERREUR(S) CRITIQUE(S)'
                : 'ℹ️  ${alerts.length} Avertissement(s)',
            style: TextStyle(
              color: hasCritical ? Colors.red[800] : Colors.amber[800],
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          ...alerts
              .take(5)
              .map(
                (alert) => Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Text(
                    '• [${alert.code}] ${alert.message}',
                    style: TextStyle(
                      color: alert.severity == 'critical'
                          ? Colors.red[700]
                          : Colors.amber[700],
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
          if (alerts.length > 5)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                '+ ${alerts.length - 5} autre(s) alerte(s)',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

================================================================================
FILE: lib/widgets/schematic_workspace.dart  [CORRIGÉ — feedback Future<bool>]
================================================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'draggable_part.dart';
import 'wire_layer.dart';
import 'alert_banner.dart';
import '../state/schematic_state.dart';
import '../state/security_state.dart';
import '../state/orchestration_state.dart';

class SchematicWorkspace extends StatelessWidget {
  const SchematicWorkspace({super.key});

  @override
  Widget build(BuildContext context) {
    final schematicState = Provider.of<SchematicState>(context);
    final securityState = Provider.of<SecurityState>(context);
    final orchestrationState = Provider.of<OrchestrationState>(context);

    return Column(
      children: [
        AlertBanner(alerts: securityState.alerts),
        _ToolBar(
          canCompile: securityState.canCompile(),
          // CORRIGÉ : le résultat Future<bool> de submitChanges() est lu —
          // si la validation échoue (alertes critiques non résolues),
          // l'utilisateur reçoit un retour visuel.
          onSubmit: () {
            () async {
              final success = await orchestrationState.submitChanges();
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      '❌ Validation impossible : résolvez les alertes critiques.',
                    ),
                    backgroundColor: Colors.red,
                    duration: Duration(seconds: 3),
                  ),
                );
              }
            }();
          },
          onRevert: orchestrationState.revertChanges,
          onExport: () {
            final contract = orchestrationState.exportToIoTContract();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '✅ Contrat exporté (v${contract.contractVersion}, '
                    '${contract.hardwareNodes.length} nœud(s)).',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
        ),
        Expanded(
          child: InteractiveViewer(
            minScale: 0.1,
            maxScale: 5.0,
            constrained: false,
            child: SizedBox(
              width: 3000,
              height: 3000,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(painter: _GridPainter()),
                    ),
                  ),
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: WireLayer(schematicState: schematicState),
                    ),
                  ),
                  ...schematicState.parts.map(
                    (part) => DraggablePart(
                      key: ValueKey(part.id),
                      part: part,
                      schematicState: schematicState,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ToolBar extends StatelessWidget {
  final bool canCompile;
  final VoidCallback onSubmit;
  final VoidCallback onRevert;
  final VoidCallback onExport;

  const _ToolBar({
    required this.canCompile,
    required this.onSubmit,
    required this.onRevert,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[100],
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: onSubmit,
            color: canCompile ? Colors.green : Colors.grey,
          ),
          IconButton(icon: const Icon(Icons.undo), onPressed: onRevert),
          IconButton(icon: const Icon(Icons.save), onPressed: onExport),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 1.0;
    for (double y = 0; y < size.height; y += 20) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (double x = 0; x < size.width; x += 20) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

================================================================================
FILE: lib/main.dart  [INCHANGÉ]
================================================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'state/schematic_state.dart';
import 'state/committed_state.dart';
import 'state/security_state.dart';
import 'state/orchestration_state.dart';
import 'widgets/schematic_workspace.dart';
import 'data/hardware_catalog.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HardwareCatalog().initialize();

  runApp(const SEIAApp());
}

class SEIAApp extends StatelessWidget {
  const SEIAApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SchematicState()),
        ChangeNotifierProvider(create: (_) => CommittedState()),
        ChangeNotifierProvider(create: (_) => SecurityState()),
        ChangeNotifierProvider<OrchestrationState>(
          create: (context) => OrchestrationState(
            schematicState: context.read<SchematicState>(),
            committedState: context.read<CommittedState>(),
            securityState: context.read<SecurityState>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'SEIA IDE - Industrial Grade',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.light,
          ),
        ),
        debugShowCheckedModeBanner: false,
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDemoProject();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SEIA IDE - Industrial Grade'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDemoProject,
            tooltip: 'Charger le projet de démonstration',
          ),
          IconButton(
            icon: const Icon(Icons.help),
            onPressed: () {},
            tooltip: 'Aide',
          ),
        ],
      ),
      body: const SchematicWorkspace(),
    );
  }

  void _loadDemoProject() {
    final schematicState = context.read<SchematicState>();
    schematicState.loadWokwiProject(_getDemoWokwiJson());
  }

  Map<String, dynamic> _getDemoWokwiJson() {
    return {
      "version": 1,
      "author": "Uri Shaked",
      "editor": "wokwi",
      "parts": [
        { "type": "wokwi-arduino-uno", "id": "uno", "top": 185, "left": 71, "attrs": {} },
        {
          "type": "wokwi-buzzer",
          "id": "buzzer",
          "top": 220,
          "left": 380,
          "rotate": 90,
          "attrs": { "volume": "0.2" }
        },
        { "type": "wokwi-pushbutton", "id": "btn1", "top": 70, "left": 0, "rotate": 90, "attrs": { "color": "red", "key": "1" } },
        { "type": "wokwi-pushbutton", "id": "btn2", "top": 70, "left": 50, "rotate": 90, "attrs": { "color": "orange", "key": "2" } },
        { "type": "wokwi-pushbutton", "id": "btn3", "top": 70, "left": 100, "rotate": 90, "attrs": { "color": "yellow", "key": "3" } },
        { "type": "wokwi-pushbutton", "id": "btn4", "top": 70, "left": 150, "rotate": 90, "attrs": { "color": "green", "key": "4" } },
        { "type": "wokwi-pushbutton", "id": "btn5", "top": 70, "left": 200, "rotate": 90, "attrs": { "color": "cyan", "key": "5" } },
        { "type": "wokwi-pushbutton", "id": "btn6", "top": 70, "left": 250, "rotate": 90, "attrs": { "color": "blue", "key": "6" } },
        { "type": "wokwi-pushbutton", "id": "btn7", "top": 70, "left": 300, "rotate": 90, "attrs": { "color": "purple", "key": "7" } },
        { "type": "wokwi-pushbutton", "id": "btn8", "top": 70, "left": 350, "rotate": 90, "attrs": { "color": "red", "key": "8" } }
      ],
      "connections": [
        [ "uno:GND.1", "buzzer:1", "black", [ "v-16", "*", "h-18" ] ],
        [ "uno:8", "buzzer:2", "gold", [ "v-24", "*", "h-10" ] ],
        [ "uno:12", "btn1:1.r", "red", [ "v-24", "h0" ] ],
        [ "uno:GND.1", "btn1:2.r", "black", [ "v-16", "h0" ] ],
        [ "uno:11", "btn2:1.r", "orange", [ "v-32", "h0" ] ],
        [ "uno:GND.1", "btn2:2.r", "black", [ "v-16", "h0" ] ],
        [ "uno:10", "btn3:1.r", "yellow", [ "v-38", "h0" ] ],
        [ "uno:GND.1", "btn3:2.r", "black", [ "v-16", "h0" ] ],
        [ "uno:9", "btn4:1.r", "green", [ "v-46", "h20" ] ],
        [ "uno:GND.1", "btn4:2.r", "black", [ "v-16", "h0" ] ],
        [ "uno:7", "btn5:1.r", "cyan", [ "v-56", "h0" ] ],
        [ "uno:GND.1", "btn5:2.r", "black", [ "v-16", "h0" ] ],
        [ "uno:6", "btn6:1.r", "blue", [ "v-48", "h0" ] ],
        [ "uno:GND.1", "btn6:2.r", "black", [ "v-16", "h0" ] ],
        [ "uno:5", "btn7:1.r", "purple", [ "v-40", "h0" ] ],
        [ "uno:GND.1", "btn7:2.r", "black", [ "v-16", "h0" ] ],
        [ "uno:4", "btn8:1.r", "red", [ "v-32", "h0" ] ],
        [ "uno:GND.1", "btn8:2.r", "black", [ "v-16", "h0" ] ]
      ]
    };
  }
}

================================================================================
FIN DU FICHIER
================================================================================
