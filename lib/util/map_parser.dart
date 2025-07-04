import 'dart:convert';
import 'dart:ui';
import 'package:flutter/services.dart';
import '../models/map_models.dart';

Future<FloorPlanMap> loadFloorPlanMap(String assetPath) async {
  final jsonString = await rootBundle.loadString(assetPath);
  final data = jsonDecode(jsonString);
  final meta = data['metadata'];
  final objects = data['objects'] as List;
  final pathConnections = <String, List<String>>{};
  final venues = <Venue>[];
  final paths = <PathNode>[];
  final wifis = <Wifi>[];
  final polygons = <Polygon>[];
  final measures = <Measure>[];

  for (final obj in objects) {
    switch (obj['type']) {
      case 'venue':
        venues.add(Venue(
          id: obj['id'],
          name: obj['venueData']['name'],
          x: obj['coordinates']['x'].toDouble(),
          y: obj['coordinates']['y'].toDouble(),
          description: obj['venueData']['description'],
          venueClass: obj['venueData']['class'],
        ));
        break;
      case 'path':
        paths.add(PathNode(
          id: obj['id'],
          x: obj['coordinates']['x'].toDouble(),
          y: obj['coordinates']['y'].toDouble(),
        ));
        break;
      case 'wifi':
        wifis.add(Wifi(
          id: obj['id'],
          x: obj['coordinates']['x'].toDouble(),
          y: obj['coordinates']['y'].toDouble(),
          description: obj['transmitterData']['description'],
        ));
        break;
      case 'polygon':
        polygons.add(Polygon(
          id: obj['id'],
          points: (obj['points'] as List)
              .map((p) => Offset(p['x'].toDouble(), p['y'].toDouble()))
              .toList(),
        ));
        break;
      case 'measure':
        final m = obj['measureData'];
        measures.add(Measure(
          id: obj['id'],
          startPoint: Offset(m['startPoint']['x'].toDouble(), m['startPoint']['y'].toDouble()),
          endPoint: Offset(m['endPoint']['x'].toDouble(), m['endPoint']['y'].toDouble()),
          pixelDistance: m['pixelDistance'].toDouble(),
          actualDistance: m['actualDistance'].toDouble(),
          scale: m['scale'].toDouble(),
        ));
        break;
    }
  }
  for (final conn in data['pathConnections']) {
    final from = conn['from'];
    final to = conn['to'];
    pathConnections.putIfAbsent(from, () => []).add(to);
    pathConnections.putIfAbsent(to, () => []).add(from);
  }
  return FloorPlanMap(
    backgroundImageBase64: meta['backgroundImageUrl'],
    canvasSize: Size(meta['canvasSize']['width'].toDouble(), meta['canvasSize']['height'].toDouble()),
    venues: venues,
    paths: paths,
    wifis: wifis,
    polygons: polygons,
    measures: measures,
    pathConnections: pathConnections,
  );
} 