//seia_ide/lib/data/hardware_catalog.dart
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
