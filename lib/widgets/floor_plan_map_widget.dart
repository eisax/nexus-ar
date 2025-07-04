import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/map_models.dart';

class FloorPlanMapWidget extends StatelessWidget {
  final FloorPlanMap map;
  final List<PathNode>? navigationPath;
  final void Function(Venue)? onVenueTap;
  final bool compact;
  final bool zoomToPath;
  const FloorPlanMapWidget({
    required this.map,
    this.navigationPath,
    this.onVenueTap,
    this.compact = false,
    this.zoomToPath = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final bgBytes = base64Decode(map.backgroundImageBase64.split(',').last);
    return FutureBuilder<ui.Image>(
      future: decodeImageFromList(bgBytes),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return CustomPaint(
          size: Size(map.canvasSize.width, map.canvasSize.height),
          painter: _FloorPlanPainter(
            map: map,
            bgImage: snapshot.data!,
            navigationPath: navigationPath,
            compact: compact,
            zoomToPath: zoomToPath,
          ),
          child: Stack(
            children: [
              ...map.venues.map((venue) => Positioned(
                left: venue.x - (compact ? 6 : 12),
                top: venue.y - (compact ? 12 : 24),
                child: GestureDetector(
                  onTap: onVenueTap != null ? () => onVenueTap!(venue) : null,
                  child: Icon(
                    Icons.location_on,
                    color: Colors.red,
                    size: compact ? 16 : 32,
                  ),
                ),
              )),
            ],
          ),
        );
      },
    );
  }
}

class _FloorPlanPainter extends CustomPainter {
  final FloorPlanMap map;
  final ui.Image bgImage;
  final List<PathNode>? navigationPath;
  final bool compact;
  final bool zoomToPath;
  _FloorPlanPainter({required this.map, required this.bgImage, this.navigationPath, this.compact = false, this.zoomToPath = false}) {
    // Print debug info for polygons
    for (final poly in map.polygons) {
      debugPrint('Polygon:');
      for (final pt in poly.points) {
        debugPrint('  (${pt.dx}, ${pt.dy})');
      }
    }
    // Print debug info for path nodes
    for (final node in map.paths) {
      debugPrint('PathNode: ${node.id} at (${node.x}, ${node.y})');
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (zoomToPath && navigationPath != null && navigationPath!.isNotEmpty) {
      // Calculate bounding box of the path
      double minX = navigationPath!.map((n) => n.x).reduce((a, b) => a < b ? a : b);
      double maxX = navigationPath!.map((n) => n.x).reduce((a, b) => a > b ? a : b);
      double minY = navigationPath!.map((n) => n.y).reduce((a, b) => a < b ? a : b);
      double maxY = navigationPath!.map((n) => n.y).reduce((a, b) => a > b ? a : b);
      const double padding = 40.0;
      minX -= padding;
      maxX += padding;
      minY -= padding;
      maxY += padding;
      // Clamp to map bounds
      minX = minX.clamp(0.0, map.canvasSize.width);
      maxX = maxX.clamp(0.0, map.canvasSize.width);
      minY = minY.clamp(0.0, map.canvasSize.height);
      maxY = maxY.clamp(0.0, map.canvasSize.height);
      final double pathWidth = maxX - minX;
      final double pathHeight = maxY - minY;
      final double scaleX = size.width / pathWidth;
      final double scaleY = size.height / pathHeight;
      final double scale = scaleX < scaleY ? scaleX : scaleY;
      // Center the path in the widget
      final double dx = (size.width - (maxX + minX) * scale / 2);
      final double dy = (size.height - (maxY + minY) * scale / 2);
      canvas.save();
      canvas.translate(dx, dy);
      canvas.scale(scale, scale);
      canvas.translate(-minX, -minY);
    }
    // Draw background
    paintImage(canvas: canvas, rect: Offset.zero & map.canvasSize, image: bgImage, fit: BoxFit.cover);

    // 1. Draw polygons (fill and thick outline)
    final polyFillPaint = Paint()
      ..color = Colors.green.withOpacity(0.18)
      ..style = PaintingStyle.fill;
    final polyOutlinePaint = Paint()
      ..color = Colors.purple
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 2 : 5;
    for (final poly in map.polygons) {
      final path = Path()..addPolygon(poly.points, true);
      canvas.drawPath(path, polyFillPaint);
      canvas.drawPath(path, polyOutlinePaint);
    }

    // 2. Draw all path connections (bright orange, thick)
    final pathPaint = Paint()
      ..color = Colors.orangeAccent
      ..strokeWidth = compact ? 2 : 6;
    for (final node in map.paths) {
      for (final conn in map.pathConnections[node.id] ?? []) {
        final other = map.paths.firstWhere((p) => p.id == conn, orElse: () => node);
        if (node.id.compareTo(other.id) < 0) { // avoid double-drawing
          canvas.drawLine(Offset(node.x, node.y), Offset(other.x, other.y), pathPaint);
        }
      }
    }

    // 3. Draw navigation path (blue, thick)
    if (navigationPath != null && navigationPath!.length > 1) {
      final navPaint = Paint()
        ..color = Colors.blueAccent
        ..strokeWidth = compact ? 4 : 10
        ..style = PaintingStyle.stroke;
      for (int i = 0; i < navigationPath!.length - 1; i++) {
        final a = navigationPath![i];
        final b = navigationPath![i + 1];
        canvas.drawLine(Offset(a.x, a.y), Offset(b.x, b.y), navPaint);
      }
    }

    // 4. Draw all path nodes as circles (magenta, thick border)
    final nodePaint = Paint()
      ..color = Colors.pink
      ..style = PaintingStyle.fill;
    final nodeBorder = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 1 : 3;
    for (final node in map.paths) {
      canvas.drawCircle(Offset(node.x, node.y), compact ? 4 : 12, nodePaint);
      canvas.drawCircle(Offset(node.x, node.y), compact ? 4 : 12, nodeBorder);
    }
    if (zoomToPath && navigationPath != null && navigationPath!.isNotEmpty) {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
} 