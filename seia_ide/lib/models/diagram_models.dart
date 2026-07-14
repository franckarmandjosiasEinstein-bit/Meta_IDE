//seia_ide/lib/models/diagram_models.dart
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
