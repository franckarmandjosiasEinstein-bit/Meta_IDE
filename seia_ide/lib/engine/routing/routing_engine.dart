//seia_ide/lib/engine/routing/routing_engine.dart
import 'package:flutter/material.dart';
import '../../models/diagram_models.dart';
import '../../state/schematic_state.dart';
import 'visibility_graph.dart';

class RoutingEngine {
  final SchematicState state;
  final double unitScale;
  final double padding;
  VisibilityGraph? _visibilityGraph;

  RoutingEngine({
    required this.state,
    this.unitScale = 6.0,
    this.padding = 10.0,
  });

  void invalidateGraph() {
    _visibilityGraph = null;
  }

  List<Offset> calculatePath({
    required Offset start,
    required Offset end,
    int laneIndex = 0,
  }) {
    if (_visibilityGraph == null) {
      _buildVisibilityGraph();
    }

    final startNode = VisibilityNode(start);
    final endNode = VisibilityNode(end);

    final tempGraph = VisibilityGraph();
    tempGraph.nodes.addAll(_visibilityGraph!.nodes);

    // 🚨 CORRIGÉ : On interroge la version publique
    _visibilityGraph!.adjacencyList.forEach((k, v) {
      tempGraph.adjacencyList[k] = List.from(v);
    });

    tempGraph.addNode(startNode);
    tempGraph.addNode(endNode);

    final obstacles = _getObstacles();

    for (final node in _visibilityGraph!.nodes) {
      tempGraph.addEdge(startNode, node, obstacles);
      tempGraph.addEdge(endNode, node, obstacles);
    }

    tempGraph.addEdge(startNode, endNode, obstacles);

    final pathPoints = tempGraph.findPath(startNode, endNode);

    if (pathPoints.isEmpty) {
      return _fallbackPath(start, end, laneIndex);
    }

    return pathPoints;
  }

  void _buildVisibilityGraph() {
    _visibilityGraph = VisibilityGraph();
    final obstacles = _getObstacles();

    for (final rect in obstacles) {
      final expandedRect = Rect.fromLTWH(
        rect.left - padding,
        rect.top - padding,
        rect.width + 2 * padding,
        rect.height + 2 * padding,
      );

      final nodes = [
        VisibilityNode(expandedRect.topLeft),
        VisibilityNode(expandedRect.topRight),
        VisibilityNode(expandedRect.bottomLeft),
        VisibilityNode(expandedRect.bottomRight),
      ];

      for (final node in nodes) {
        _visibilityGraph!.addNode(node);
      }

      _visibilityGraph!.addEdge(nodes[0], nodes[1], obstacles);
      _visibilityGraph!.addEdge(nodes[0], nodes[2], obstacles);
      _visibilityGraph!.addEdge(nodes[1], nodes[3], obstacles);
      _visibilityGraph!.addEdge(nodes[2], nodes[3], obstacles);
    }

    final nodes = _visibilityGraph!.nodes.toList();
    for (var i = 0; i < nodes.length; i++) {
      for (var j = i + 1; j < nodes.length; j++) {
        _visibilityGraph!.addEdge(nodes[i], nodes[j], obstacles);
      }
    }
  }

  List<Rect> _getObstacles() {
    return state.parts.map((part) => _getPartRect(part)).toList();
  }

  Rect _getPartRect(DiagramPart part) {
    final pinData = ComponentPinDatabase.get(part.type);
    if (pinData == null) {
      return Rect.fromLTWH(part.left, part.top, 100, 50);
    }
    return Rect.fromLTWH(
      part.left,
      part.top,
      pinData.size.width * unitScale,
      pinData.size.height * unitScale,
    );
  }

  List<Offset> _fallbackPath(Offset start, Offset end, int laneIndex) {
    final laneOffset = (laneIndex % 8) * 6.0 - 20.0;
    if ((end.dx - start.dx).abs() > (end.dy - start.dy).abs()) {
      final midX = start.dx + (end.dx - start.dx) / 2 + laneOffset;
      return [start, Offset(midX, start.dy), Offset(midX, end.dy), end];
    } else {
      final midY = start.dy + (end.dy - start.dy) / 2 + laneOffset;
      return [start, Offset(start.dx, midY), Offset(end.dx, midY), end];
    }
  }
}
