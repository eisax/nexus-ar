import 'package:flutter/material.dart';
import '../models/poi.dart';

class NavigationViewModel extends ChangeNotifier {
  POI? selectedPOI;
  bool navigationStarted = false;
  bool arrived = false;

  final List<POI> pois = [
    POI(id: '1', name: 'Reception', address: 'Main Entrance', x: 0, y: 0),
    POI(id: '2', name: 'Conference Room', address: 'First Floor', x: 10, y: 5),
    POI(id: '3', name: 'Cafeteria', address: 'Ground Floor', x: -5, y: -10),
    POI(id: '4', name: 'Office 1', address: 'Second Floor', x: 15, y: 10),
  ];

  void selectPOI(POI poi) {
    selectedPOI = poi;
    notifyListeners();
  }

  void startNavigation() {
    navigationStarted = true;
    arrived = false;
    notifyListeners();
  }

  void arrive() {
    arrived = true;
    notifyListeners();
  }

  void reset() {
    selectedPOI = null;
    navigationStarted = false;
    arrived = false;
    notifyListeners();
  }
} 