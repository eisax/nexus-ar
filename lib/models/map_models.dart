import 'dart:ui';

class Venue {
  final String id;
  final String name;
  final double x;
  final double y;
  final String? description;
  final String? venueClass;
  Venue({
    required this.id,
    required this.name,
    required this.x,
    required this.y,
    this.description,
    this.venueClass,
  });
}

class PathNode {
  final String id;
  final double x;
  final double y;
  final List<String> connections;
  PathNode({
    required this.id,
    required this.x,
    required this.y,
    this.connections = const [],
  });
}

class Wifi {
  final String id;
  final double x;
  final double y;
  final String description;
  Wifi({
    required this.id,
    required this.x,
    required this.y,
    required this.description,
  });
}

class Polygon {
  final String id;
  final List<Offset> points;
  Polygon({required this.id, required this.points});
}

class Measure {
  final String id;
  final Offset startPoint;
  final Offset endPoint;
  final double pixelDistance;
  final double actualDistance;
  final double scale;
  Measure({
    required this.id,
    required this.startPoint,
    required this.endPoint,
    required this.pixelDistance,
    required this.actualDistance,
    required this.scale,
  });
}

class FloorPlanMap {
  final String backgroundImageBase64;
  final Size canvasSize;
  final List<Venue> venues;
  final List<PathNode> paths;
  final List<Wifi> wifis;
  final List<Polygon> polygons;
  final List<Measure> measures;
  final Map<String, List<String>> pathConnections;
  FloorPlanMap({
    required this.backgroundImageBase64,
    required this.canvasSize,
    required this.venues,
    required this.paths,
    required this.wifis,
    required this.polygons,
    required this.measures,
    required this.pathConnections,
  });
} 