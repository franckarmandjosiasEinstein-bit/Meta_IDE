//seia_ide/lib/utils/svg_parser.dart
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

