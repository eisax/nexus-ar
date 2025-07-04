import 'package:flutter/material.dart';
import 'package:getwidget/getwidget.dart';
import '../util/map_parser.dart';
import '../widgets/floor_plan_map_widget.dart';
import '../widgets/poi_selection_modal.dart';
import '../models/map_models.dart';
import '../models/poi.dart';
import 'location_summary_modal.dart';
import 'navigation_view.dart';
import '../util/pathfinding.dart';
import 'dart:math' as math;

class MapPreviewBottomSheet extends StatefulWidget {
  final void Function(Venue)? onProceed;
  const MapPreviewBottomSheet({this.onProceed, super.key});

  @override
  State<MapPreviewBottomSheet> createState() => _MapPreviewBottomSheetState();
}

class _MapPreviewBottomSheetState extends State<MapPreviewBottomSheet> {
  bool _loading = true;
  dynamic _map;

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

  void _showPOIModal() {
    final parentContext = context; // Capture the parent context
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => POISelectionModal(
            venues: _map.venues,
            onVenueSelected: (venue) async {
              print('POI selected: \\${venue.name}');
              Navigator.pop(context); // Close POI selection modal
              // Find closest path node to venue (endNode)
              final Map<String, PathNode> nodes = {
                for (var n in _map.paths) n.id: n,
              };
              final endNode = (_map.paths as List<PathNode>).reduce((a, b) {
                final da =
                    (a.x - venue.x) * (a.x - venue.x) +
                    (a.y - venue.y) * (a.y - venue.y);
                final db =
                    (b.x - venue.x) * (b.x - venue.x) +
                    (b.y - venue.y) * (b.y - venue.y);
                return da < db ? a : b;
              });
              // Pick a random start node that is not the end node
              final random = math.Random();
              final possibleStarts =
                  _map.paths.where((n) => n.id != endNode.id).toList();
              final startNode =
                  possibleStarts[random.nextInt(possibleStarts.length)];
              final path = findShortestPath(
                nodes,
                _map.pathConnections,
                startNode.id,
                endNode.id,
              );
              double totalDistance = 0.0;
              for (int i = 0; i < path.length - 1; i++) {
                final a = path[i];
                final b = path[i + 1];
                totalDistance += math.sqrt(
                  (a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y),
                );
              }
              // Estimate duration (walking speed ~1.4 m/s)
              final duration = Duration(seconds: (totalDistance / 1.4).round());
              final poi = POI(
                id: venue.id,
                name: venue.name,
                address: venue.description ?? '',
                x: venue.x,
                y: venue.y,
              );
              print('Showing LocationSummaryModal');
              final result = await showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(14),
                      topRight: Radius.circular(14),
                    ),
                  ),
                  child: LocationSummaryModal(
                    poi: poi,
                    distance: totalDistance,
                    duration: duration,
                    map: _map,
                    path: path,
                    key: UniqueKey(),
                    showCancel: true,
                  ),
                ),
              );
              print('Dialog result: \\${result}');
              if (result == true) {
                print('Navigating to NavigationView');
                // Build navData for NavigationView
                final navData = {
                  'map': {
                    'rooms':
                        _map.paths
                            .map((n) => {'id': n.id, 'x': n.x, 'y': n.y})
                            .toList(),
                  },
                  'navigation': {
                    'start': startNode.id,
                    'end': endNode.id,
                    'steps': [
                      for (int i = 1; i < path.length; i++)
                        {'from': path[i - 1].id, 'to': path[i].id},
                    ],
                  },
                };
                Navigator.of(parentContext).push(
                  MaterialPageRoute(
                    builder:
                        (context) => NavigationView(
                          poi: poi,
                          distance: totalDistance,
                          duration: duration,
                          navData: navData,
                        ),
                  ),
                );
              } else {
                print('Dialog dismissed without confirmation');
              }
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(14),
          topRight: Radius.circular(14),
        ),
      ),
      child: GFAnimation(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutBack,
        type: GFAnimationType.scaleTransition,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Campus Map Preview',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Text(
                      'Preview Map Available - Campus',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 220,
                  child:
                      _loading
                          ? const Center(child: CircularProgressIndicator())
                          : LayoutBuilder(
                            builder: (context, constraints) {
                              final double previewWidth = constraints.maxWidth;
                              final double mapWidth = _map.canvasSize.width;
                              final double mapHeight = _map.canvasSize.height;
                              final double aspect = mapWidth / mapHeight;
                              final double previewHeight =
                                  previewWidth / aspect;
                              return Center(
                                child: FittedBox(
                                  fit: BoxFit.contain,
                                  child: SizedBox(
                                    width: mapWidth,
                                    height: mapHeight,
                                    child: FloorPlanMapWidget(map: _map),
                                  ),
                                ),
                              );
                            },
                          ),
                ),
                const SizedBox(height: 24),
                GFButton(
                  onPressed: _loading ? null : _showPOIModal,
                  text: "Proceed to Navigating",
                  textStyle: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  fullWidthButton: true,
                  color: Color(0xFFFDB623),
                  
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
