import 'package:flutter/material.dart';
import 'package:getwidget/getwidget.dart';
import 'package:provider/provider.dart';
import '../viewmodels/navigation_viewmodel.dart';
import '../widgets/poi_selection_modal.dart';
import '../widgets/location_summary_modal.dart';
import '../models/poi.dart';
import 'dart:math' as math;
import '../models/map_models.dart';
import '../util/map_parser.dart';
import '../util/pathfinding.dart';
import '../widgets/floor_plan_map_widget.dart';

class MapCameraView extends StatefulWidget {
  const MapCameraView({super.key});

  @override
  State<MapCameraView> createState() => _MapCameraViewState();
}

class _MapCameraViewState extends State<MapCameraView> {
  FloorPlanMap? _map;
  Venue? _selectedVenue;
  List<PathNode>? _navPath;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMap();
  }

  Future<void> _loadMap() async {
    final map = await loadFloorPlanMap('assets/map/floor_plan_mapping.json');
    setState(() {
      _map = map;
      _loading = false;
    });
  }

  void _onVenueTap(Venue venue) async {
    setState(() {
      _selectedVenue = venue;
    });
    // Find closest path node to venue
    final startNode = _map!.paths.first;
    final endNode = _map!.paths.reduce((a, b) =>
      (math.pow(a.x - venue.x, 2) + math.pow(a.y - venue.y, 2)) <
      (math.pow(b.x - venue.x, 2) + math.pow(b.y - venue.y, 2)) ? a : b);
    final nodesMap = {for (var n in _map!.paths) n.id: n};
    final path = findShortestPath(nodesMap, _map!.pathConnections, startNode.id, endNode.id);
    setState(() {
      _navPath = path;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _map == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: GFAppBar(title: const Text('Map & Navigation')),
      body: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: FloorPlanMapWidget(
              map: _map!,
              navigationPath: _navPath,
              onVenueTap: _onVenueTap,
            ),
          ),
        ),
      ),
    );
  }
} 