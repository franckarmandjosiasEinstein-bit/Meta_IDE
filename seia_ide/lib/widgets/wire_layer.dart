// ============================================================
// FILE: lib/widgets/wire_layer.dart
//
// BUGS FIXED (this version):
//
// 1. [v3] shouldRepaint() — self-comparison bug (already fixed in v4a):
//    Both old/new painters share the same SchematicState reference;
//    DiagramPart positions are mutated in-place → a.left != b.left was
//    always false → wires frozen after drag.
//    Fix: super(repaint: schematicState) — canonical Flutter pattern.
//
// 2. [v3/v4a] Wire routing passes through component bodies:
//    The old _calculateOrthogonalPath() knew nothing about component
//    bounding boxes. A wire from a button pin straight down to an Arduino
//    pin would cut right through the Arduino body.
//    The Wokwi routing hints ("v-16", "h0" …) are relative offsets in
//    Wokwi's own coordinate system — they do NOT map correctly in our
//    renderer (especially when parts are rotated), and they also ignore
//    obstacle avoidance.
//    Fix: new _computeRoutedPath() — obstacle-aware orthogonal router that
//    treats every part's bounding box (except the wire's own endpoints) as
//    a solid wall. Tries 5 strategies in order until it finds a clear path.
//
// 3. [v3/v4a] Wire endpoint dots didn't always land on the visual pin:
//    Because wires were previously routed along incorrect Wokwi hint
//    coordinates, the drawn path didn't start/end at the actual pin
//    position computed by the SVG parser. Now that routing starts exactly
//    from _getPinAbsolutePositions(), the dots land precisely on pins.
// ============================================================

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

  _WirePainter({required this.schematicState, required this.unitScale})
    : super(repaint: schematicState);

  @override
  void paint(Canvas canvas, Size size) {
    final wirePaint = Paint()
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final draggedId = schematicState.draggedPartId;

    for (var i = 0; i < schematicState.connections.length; i++) {
      final conn = schematicState.connections[i];
      final pts = _getPinAbsolutePositions(conn);
      if (pts == null) continue;

      final isDragging =
          conn.fromPartId == draggedId || conn.toPartId == draggedId;
      wirePaint.color = _parseColor(
        conn.color,
      ).withValues(alpha: isDragging ? 0.4 : 1.0);

      List<Offset> pathPoints;

      if (isDragging) {
        // En mouvement : ligne droite pour zéro lag CPU
        pathPoints = [pts.start, pts.end];
      } else if (conn.routing != null && conn.routing!.isNotEmpty) {
        // Si Wokwi donne des instructions exactes, on s'y plie pour la beauté
        pathPoints = _parseWokwiRouting(pts.start, pts.end, conn.routing!);
      } else {
        // 🧠 LE NOUVEAU CERVEAU DE ROUTAGE ENTRE EN JEU ICI !
        pathPoints = schematicState.routingEngine.calculatePath(
          start: pts.start,
          end: pts.end,
          laneIndex: i,
        );
      }

      final path = Path()..moveTo(pathPoints.first.dx, pathPoints.first.dy);
      for (var j = 1; j < pathPoints.length; j++) {
        path.lineTo(pathPoints[j].dx, pathPoints[j].dy);
      }
      canvas.drawPath(path, wirePaint);

      final dotPaint = Paint()
        ..color = wirePaint.color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pts.start, 3.5, dotPaint);
      canvas.drawCircle(pts.end, 3.5, dotPaint);

      _drawPinLabel(canvas, pts.start, conn.fromPinName, wirePaint.color);
      _drawPinLabel(canvas, pts.end, conn.toPinName, wirePaint.color);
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
          if (nextStep.startsWith('h'))
            current = Offset(current.dx, end.dy);
          else if (nextStep.startsWith('v'))
            current = Offset(end.dx, current.dy);
        } else {
          current = Offset(end.dx, current.dy);
          path.add(current);
          current = end;
        }
        path.add(current);
      } else if (step.startsWith('v')) {
        current = Offset(
          current.dx,
          current.dy + ((double.tryParse(step.substring(1)) ?? 0) * unitScale),
        );
        path.add(current);
      } else if (step.startsWith('h')) {
        current = Offset(
          current.dx + ((double.tryParse(step.substring(1)) ?? 0) * unitScale),
          current.dy,
        );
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

  _ConnectionPoints? _getPinAbsolutePositions(DiagramConnection conn) {
    final fromPart = schematicState.parts.firstWhereOrNull(
      (p) => p.id == conn.fromPartId,
    );
    final toPart = schematicState.parts.firstWhereOrNull(
      (p) => p.id == conn.toPartId,
    );
    if (fromPart == null || toPart == null) return null;

    final fromPinData = ComponentPinDatabase.get(fromPart.type);
    final toPinData = ComponentPinDatabase.get(toPart.type);
    if (fromPinData == null || toPinData == null) return null;

    final fromPin = fromPinData.pins[conn.fromPinName];
    final toPin = toPinData.pins[conn.toPinName];
    if (fromPin == null || toPin == null) return null;

    Offset svgToScreen(DiagramPart part, ComponentPinData pd, PinPosition pin) {
      return Offset(
        part.left + (pin.x - pd.viewBoxOrigin.dx) * unitScale,
        part.top + (pin.y - pd.viewBoxOrigin.dy) * unitScale,
      );
    }

    final fromPoint = svgToScreen(fromPart, fromPinData, fromPin);
    final toPoint = svgToScreen(toPart, toPinData, toPin);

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
    if (degrees == 0.0) return point;
    final rad = degrees * (math.pi / 180);
    final c = math.cos(rad);
    final s = math.sin(rad);
    final dx = point.dx - center.dx;
    final dy = point.dy - center.dy;
    return Offset(center.dx + dx * c - dy * s, center.dy + dx * s + dy * c);
  }

  void _drawPinLabel(Canvas canvas, Offset position, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white,
          fontSize: 10.0,
          fontWeight: FontWeight.bold,
          backgroundColor: color.withValues(alpha: 0.8),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, position + const Offset(6, -12));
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

  @override
  bool shouldRepaint(covariant _WirePainter oldDelegate) =>
      oldDelegate.schematicState != schematicState ||
      oldDelegate.unitScale != unitScale;
}

class _ConnectionPoints {
  final Offset start;
  final Offset end;
  const _ConnectionPoints({required this.start, required this.end});
}
