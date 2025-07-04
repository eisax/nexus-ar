import 'dart:math';
import '../models/map_models.dart';

List<PathNode> findShortestPath(
  Map<String, PathNode> nodes,
  Map<String, List<String>> connections,
  String startId,
  String endId,
) {
  final distances = <String, double>{};
  final previous = <String, String?>{};
  final unvisited = Set<String>.from(nodes.keys);

  for (final id in nodes.keys) {
    distances[id] = double.infinity;
    previous[id] = null;
  }
  distances[startId] = 0;

  while (unvisited.isNotEmpty) {
    final current = unvisited.reduce((a, b) =>
      (distances[a]! < distances[b]!) ? a : b);
    if (current == endId || distances[current] == double.infinity) break;
    unvisited.remove(current);
    for (final neighbor in connections[current] ?? []) {
      if (!unvisited.contains(neighbor)) continue;
      final dx = nodes[current]!.x - nodes[neighbor]!.x;
      final dy = nodes[current]!.y - nodes[neighbor]!.y;
      final dist = sqrt(dx * dx + dy * dy);
      final alt = distances[current]! + dist;
      if (alt < distances[neighbor]!) {
        distances[neighbor] = alt;
        previous[neighbor] = current;
      }
    }
  }
  // Reconstruct path
  final path = <PathNode>[];
  String? u = endId;
  while (u != null) {
    path.insert(0, nodes[u]!);
    u = previous[u];
  }
  if (path.isNotEmpty && path.first.id == startId) {
    return path;
  }
  return [];
} 