import 'package:flutter/material.dart';
import 'package:getwidget/getwidget.dart';
import 'package:threejs_flutter_webview/util/dimensions.dart';
import '../models/map_models.dart';

class POISelectionModal extends StatefulWidget {
  final List<Venue> venues;
  final void Function(Venue) onVenueSelected;
  const POISelectionModal({
    required this.venues,
    required this.onVenueSelected,
    super.key,
  });

  @override
  State<POISelectionModal> createState() => _POISelectionModalState();
}

class _POISelectionModalState extends State<POISelectionModal> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final filtered =
        widget.venues
            .where(
              (v) =>
                  v.name.toLowerCase().contains(search.toLowerCase()) ||
                  (v.description ?? '').toLowerCase().contains(
                    search.toLowerCase(),
                  ),
            )
            .toList();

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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxHeight = MediaQuery.of(context).size.height * 0.5;
                return ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxHeight),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Points of Interest',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            'Navigate and create routes to any points of interest around your fascility',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: Dimensions.paddingSizeExtraLarge),
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search for point of interest',
                          border: OutlineInputBorder(),
                          fillColor: Colors.white,
                        ),
                        onChanged: (val) => setState(() => search = val),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: filtered.length,
                          itemBuilder: (context, idx) {
                            final venue = filtered[idx];
                            return GFListTile(
                              icon: SizedBox(
                                width: 24,
                                child: Image.asset("assets/images/point.png"),
                              ),
                              titleText: venue.name,
                              subTitleText: venue.description ?? '',
                              onTap: () {
                                widget.onVenueSelected(venue);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
