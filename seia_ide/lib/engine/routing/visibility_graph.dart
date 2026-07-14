//seia_ide/lib/engine/routing/visibility_graph.dart
import 'package:flutter/material.dart';
import 'package:collection/collection.dart';

class VisibilityNode {
  final Offset point;
  VisibilityNode(this.point);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is VisibilityNode && point == other.point;

  @override
  int get hashCode => point.hashCode;
}

class VisibilityGraph {
  final List<VisibilityNode> nodes = [];

  // 🚨 CORRIGÉ : On enlève le '_' pour la rendre publique
  final Map<VisibilityNode, List<VisibilityNode>> adjacencyList = {};

  void addNode(VisibilityNode node) {
    if (!nodes.contains(node)) {
      nodes.add(node);
      adjacencyList[node] = [];
    }
  }

  void addEdge(VisibilityNode a, VisibilityNode b, List<Rect> obstacles) {
    if (a == b) return;
    if (_isVisible(a.point, b.point, obstacles)) {
      if (!adjacencyList[a]!.contains(b)) adjacencyList[a]!.add(b);
      if (!adjacencyList[b]!.contains(a)) adjacencyList[b]!.add(a);
    }
  }

  bool _isVisible(Offset a, Offset b, List<Rect> obstacles) {
    for (final obstacle in obstacles) {
      if (_segmentIntersectsRect(a, b, obstacle)) return false;
    }
    return true;
  }

  bool _segmentIntersectsRect(Offset a, Offset b, Rect rect) {
    final inner = rect.deflate(1.0);
    if (inner.contains(a) || inner.contains(b)) return true;

    return _segsCross(a, b, rect.topLeft, rect.topRight) ||
        _segsCross(a, b, rect.topRight, rect.bottomRight) ||
        _segsCross(a, b, rect.bottomRight, rect.bottomLeft) ||
        _segsCross(a, b, rect.bottomLeft, rect.topLeft);
  }

  bool _segsCross(Offset a1, Offset a2, Offset b1, Offset b2) {
    final d1 = _cross2d(b1, b2, a1);
    final d2 = _cross2d(b1, b2, a2);
    final d3 = _cross2d(a1, a2, b1);
    final d4 = _cross2d(a1, a2, b2);
    return (d1 * d2 < 0) && (d3 * d4 < 0);
  }

  double _cross2d(Offset o, Offset a, Offset b) =>
      (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);

  List<Offset> findPath(VisibilityNode start, VisibilityNode end) {
    if (start == end) return [start.point];

    final distances = <VisibilityNode, double>{};
    final previous = <VisibilityNode, VisibilityNode>{};

    for (final node in nodes) {
      distances[node] = double.infinity;
    }
    distances[start] = 0.0;

    final priorityQueue = PriorityQueue<VisibilityNode>(
      (a, b) => distances[a]!.compareTo(distances[b]!),
    );
    priorityQueue.add(start);

    while (priorityQueue.isNotEmpty) {
      final current = priorityQueue.removeFirst();

      if (current == end) return _reconstructPath(previous, end);

      for (final neighbor in adjacencyList[current]!) {
        final alt =
            distances[current]! + (current.point - neighbor.point).distance;
        if (alt < distances[neighbor]!) {
          distances[neighbor] = alt;
          previous[neighbor] = current;
          priorityQueue.add(neighbor);
        }
      }
    }
    return [];
  }

  List<Offset> _reconstructPath(
    Map<VisibilityNode, VisibilityNode> previous,
    VisibilityNode end,
  ) {
    final path = <Offset>[end.point];
    VisibilityNode? current = previous[end];
    while (current != null) {
      path.add(current.point);
      current = previous[current];
    }
    return path.reversed.toList();
  }
}
