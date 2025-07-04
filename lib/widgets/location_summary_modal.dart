import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:getwidget/getwidget.dart';
import '../models/poi.dart';
import '../models/map_models.dart';
import '../widgets/floor_plan_map_widget.dart';

class LocationSummaryModal extends StatelessWidget {
  final POI poi;
  final double distance;
  final Duration duration;
  final bool showCancel;
  final FloorPlanMap map;
  final List<PathNode> path;

  const LocationSummaryModal({
    required this.poi,
    required this.distance,
    required this.duration,
    required this.map,
    required this.path,
    this.showCancel = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.6,
      child: GFAnimation(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutBack,
        type: GFAnimationType.scaleTransition,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
               

                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/point.png',
                      width: 24,
                      height: 24,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        poi.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Estimations',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Distance: ${distance.toStringAsFixed(1)} m',
                          style: const TextStyle(fontSize: 16),
                        ),
                        Text(
                          'Time: ${duration.inMinutes} min',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 44),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(width: 1, color: Color(0xFFFDB623)),
                  ),
                  height: 100,
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.fitHeight,
                    child: SizedBox(
                      width: map.canvasSize.width,
                      height: map.canvasSize.height,
                      child: FloorPlanMapWidget(
                        map: map,
                        navigationPath: path,
                        compact: true,
                        zoomToPath: false,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                GFButton(
                  onPressed: () {
                    Navigator.pop(context, true);
                  },
                  text: 'Get Directions',
                  type: GFButtonType.solid,
                  color: Color(0xFFFDB623),
                  blockButton: true,
                ),
                if (showCancel)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: GFButton(
                      onPressed: () {
                        Navigator.pop(context, null);
                      },
                      text: 'Cancel',
                      type: GFButtonType.outline,
                      color: Color(0xffFDB623),
                      blockButton: true,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
