import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:math' as math;
import '../util/map_parser.dart';
import '../models/map_models.dart';
import '../util/pathfinding.dart';

class ThreeJSWebViewPage extends StatefulWidget {
  const ThreeJSWebViewPage({super.key});
  @override
  State<ThreeJSWebViewPage> createState() => _ThreeJSWebViewPageState();
}

class _ThreeJSWebViewPageState extends State<ThreeJSWebViewPage> {
  late final WebViewController _controller = WebViewController();
  String? _htmlContent;
  StreamSubscription<CompassEvent>? _compassSub;
  StreamSubscription<AccelerometerEvent>? _accelerometerSub;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSub;
  double? _lastPitch;
  double? _lastHeading;
  bool _compassCalibrated = false;
  int _compassCalibrationAttempts = 0;
  static const int maxCalibrationAttempts = 10;

  CameraController? _cameraController;
  Future<void>? _initializeCameraFuture;

  // Dynamic map data
  dynamic _map;
  bool _loading = true;
  String? _selectedStart;
  String? _selectedEnd;

  List<String> _directions = [];
  List<Map<String, String>> _stepsWithBearing = [];

  // Sensor data with filtering
  final List<double> _headingBuffer = [];
  final List<double> _pitchBuffer = [];
  static const int bufferSize = 5;

  @override
  void initState() {
    super.initState();
    _init();
    _startSensors();
  }

  Future<void> _init() async {
    await _requestPermissions();
    await _loadMap();
    _loadHtmlFromAssets();
    _initCamera();
  }

  Future<void> _loadMap() async {
    final map = await loadFloorPlanMap('assets/map/floor_plan_mapping.json');
    setState(() {
      _map = map;
      _loading = false;
      // Set default start and end from available path nodes
      if (_map.paths.isNotEmpty) {
        _selectedStart = _map.paths.first.id;
        _selectedEnd = _map.paths.isNotEmpty ? _map.paths.last.id : _map.paths.first.id;
      }
    });
  }

  Future<void> _requestPermissions() async {
    // Request multiple permissions
    final locationStatus = await Permission.locationWhenInUse.request();
    final cameraStatus = await Permission.camera.request();
    
    if (locationStatus.isGranted && cameraStatus.isGranted) {
      _startCompass();
    } else {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Permissions Required'),
            content: const Text('Location and camera permissions are required for AR navigation.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _loadHtmlFromAssets() async {
    try {
      String fileHtml = await rootBundle.loadString('assets/three_scene.html');
      print('HTML loaded successfully, length: ${fileHtml.length}');
      
      setState(() {
        _htmlContent = fileHtml;
      });
      
      // Initialize WebView controller with better error handling
      _controller
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0x00000000))
        ..setNavigationDelegate(NavigationDelegate(
          onPageFinished: (url) {
            print('WebView page finished loading');
            // Add a small delay and then send navigation data
            Future.delayed(const Duration(milliseconds: 500), () {
              if (_selectedStart != null && _selectedEnd != null) {
                _sendNavigationData(_selectedStart!, _selectedEnd!);
              }
            });
          },
          onWebResourceError: (error) {
            print('WebView error: ${error.description}');
          },
          onNavigationRequest: (request) {
            print('Navigation request: ${request.url}');
            return NavigationDecision.navigate;
          },
        ));
      
      // Clear cache and load HTML
      print('Clearing WebView cache...');
      await _controller.clearCache();
      await _controller.clearLocalStorage();
      
      print('Loading HTML content...');
      await _controller.loadHtmlString(fileHtml);
      
      // Test the JavaScript function after a delay
      Future.delayed(const Duration(milliseconds: 2000), () async {
        try {
          print('Testing JavaScript function...');
          final result = await _controller.runJavaScriptReturningResult('window.testFunction()');
          print('Test function result: $result');
        } catch (e) {
          print('Error calling test function: $e');
        }
      });
      
      print('WebView controller initialized');
    } catch (e) {
      print('Error loading HTML: $e');
    }
  }

  void _changeCubeColor() {
    _controller.runJavaScript('window.updateCubeColor(0x0000ff);');
  }

  void _startSensors() {
    _accelerometerSub = accelerometerEvents.listen((AccelerometerEvent event) {
      // Calculate pitch from accelerometer data with filtering
      final x = event.x;
      final y = event.y;
      final z = event.z;
      final pitch = math.atan2(-x, math.sqrt(y * y + z * z));
      
      // Add to buffer and get filtered value
      _pitchBuffer.add(pitch);
      if (_pitchBuffer.length > bufferSize) {
        _pitchBuffer.removeAt(0);
      }
      
      _lastPitch = _getFilteredValue(_pitchBuffer);
    });

    _gyroscopeSub = gyroscopeEvents.listen((GyroscopeEvent event) {
      // Handle gyroscope data if needed
      // Currently not used but available for future enhancements
    });
  }

  void _startCompass() {
    _compassSub = FlutterCompass.events?.listen((event) {
      final heading = event.heading;
      if (heading != null) {
        // Add to buffer and get filtered value
        _headingBuffer.add(heading);
        if (_headingBuffer.length > bufferSize) {
          _headingBuffer.removeAt(0);
        }
        
        final filteredHeading = _getFilteredValue(_headingBuffer);
        _lastHeading = filteredHeading;
        
        // Check for compass calibration
        if (!_compassCalibrated && _compassCalibrationAttempts < maxCalibrationAttempts) {
          _checkCompassCalibration(filteredHeading);
        }
        
        // Send sensor data to JS (always send, but with calibration status)
        final pitch = _lastPitch ?? 0.0;
        _sendSensorDataToJS(filteredHeading, pitch);
      }
    });
  }

  double _getFilteredValue(List<double> buffer) {
    if (buffer.isEmpty) return 0.0;
    
    // Simple moving average filter
    final sum = buffer.reduce((a, b) => a + b);
    return sum / buffer.length;
  }

  void _checkCompassCalibration(double heading) {
    _compassCalibrationAttempts++;
    
    // Check if we have enough stable readings
    if (_headingBuffer.length >= bufferSize) {
      final variance = _calculateVariance(_headingBuffer);
      
      // If variance is low enough, consider compass calibrated
      if (variance < 5.0) { // 5 degrees variance threshold
        _compassCalibrated = true;
        print('Compass calibrated successfully after $_compassCalibrationAttempts attempts');
        
        // Show calibration success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Compass calibrated successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    }
    
    // If max attempts reached, show warning
    if (_compassCalibrationAttempts >= maxCalibrationAttempts && !_compassCalibrated) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Compass calibration failed. Please move your device in a figure-8 pattern.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  double _calculateVariance(List<double> values) {
    if (values.isEmpty) return 0.0;
    
    final mean = values.reduce((a, b) => a + b) / values.length;
    final squaredDifferences = values.map((value) => math.pow(value - mean, 2));
    final variance = squaredDifferences.reduce((a, b) => a + b) / values.length;
    
    return variance;
  }

  void _sendSensorDataToJS(double heading, double pitch) {
    try {
      final sensorData = {
        'compass': heading,
        'pitch': pitch,
        'gyro': {
          'x': 0.0, // Placeholder for gyroscope data
          'y': 0.0,
          'z': 0.0
        },
        'location': {
          'latitude': 0.0, // Placeholder for GPS data
          'longitude': 0.0,
          'altitude': 0.0
        }
      };
      
      final sensorJson = jsonEncode(sensorData);
      print('Sending sensor data to JS: $sensorJson');
      
      _controller.runJavaScript('''
        try {
          if (typeof window.updateARSensors === 'function') {
            window.updateARSensors($sensorJson);
          } else {
            console.error('updateARSensors function not found');
          }
        } catch (error) {
          console.error('Error in updateARSensors:', error);
        }
      ''');
    } catch (e) {
      print('Error sending sensor data to JS: $e');
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        final camera = cameras.first;
        _cameraController = CameraController(
          camera,
          ResolutionPreset.high,
          enableAudio: false,
        );
        _initializeCameraFuture = _cameraController!.initialize();
        setState(() {});
      }
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  void _sendNavigationData(String startId, String endId) {
    if (_map == null) return;

    print('Sending navigation data from $startId to $endId');

    // Find the path nodes
    final Map<String, PathNode> nodes = {for (var n in _map.paths) n.id: n};
    final startNode = _map.paths.firstWhere((n) => n.id == startId);
    final endNode = _map.paths.firstWhere((n) => n.id == endId);
    
    // Find shortest path
    final path = findShortestPath(nodes, _map.pathConnections, startId, endId);
    print('Path found with ${path.length} nodes');
    
    // Build navigation data with pathNodes
    final navData = {
      'pathNodes': path.map((node) => {
        'id': node.id,
        'x': node.x,
        'y': node.y,
      }).toList(),
    };

    final navJson = jsonEncode(navData);
    print('Sending navigation data: $navJson');
    
    // Try to call the JavaScript function with error handling
    _controller.runJavaScript('''
      console.log('Flutter calling renderNavigationPath');
      try {
        if (typeof window.renderNavigationPath === 'function') {
          window.renderNavigationPath($navJson);
        } else {
          console.error('renderNavigationPath function not found');
        }
      } catch (error) {
        console.error('Error in renderNavigationPath:', error);
      }
    ''');
    
    // Update directions
    _updateDirections(path);
  }

  void _updateDirections(List<PathNode> path) {
    List<String> directions = [];
    List<Map<String, String>> steps = [];

    for (int i = 0; i < path.length - 1; i++) {
      final from = path[i];
      final to = path[i + 1];
      
      // Calculate bearing
      final dx = to.x - from.x;
      final dy = to.y - from.y;
      double bearingRad = math.atan2(dy, dx);
      double bearingDeg = bearingRad * 180 / math.pi;
      if (bearingDeg < 0) bearingDeg += 360;
      
      // Calculate distance
      final distance = math.sqrt(dx * dx + dy * dy);
      
      String turn = "";
      if (i > 0) {
        // Calculate turn direction
        final prev = path[i - 1];
        final curr = path[i];
        final next = path[i + 1];
        final dx1 = curr.x - prev.x;
        final dy1 = curr.y - prev.y;
        final dx2 = next.x - curr.x;
        final dy2 = next.y - curr.y;
        final angle = (dx1 * dy2 - dy1 * dx2);
        if (angle > 0) {
          turn = "Turn left, ";
        } else if (angle < 0) {
          turn = "Turn right, ";
        } else {
          turn = "Go straight, ";
        }
      }
      
      final action = "${turn}Walk ${distance.toStringAsFixed(1)} meters (bearing: ${bearingDeg.toStringAsFixed(1)}°)";
      steps.add({
        "from": from.id,
        "to": to.id,
        "action": action,
        "bearing": bearingDeg.toStringAsFixed(1),
      });
      directions.add(action);
    }

    setState(() {
      _directions = directions;
      _stepsWithBearing = steps;
    });
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    _accelerometerSub?.cancel();
    _gyroscopeSub?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_htmlContent == null || _loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('AR Navigation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.color_lens),
            onPressed: _changeCubeColor,
            tooltip: 'Change Cube Color',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              // Reset compass calibration
              setState(() {
                _compassCalibrated = false;
                _compassCalibrationAttempts = 0;
                _headingBuffer.clear();
                _pitchBuffer.clear();
              });
            },
            tooltip: 'Recalibrate Compass',
          ),
        ],
      ),
      body: Column(
        children: [
          // Compass calibration status
          if (!_compassCalibrated)
            Container(
              width: double.infinity,
              color: Colors.orange,
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Calibrating compass... (${_compassCalibrationAttempts}/$maxCalibrationAttempts)',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Text('From:'),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _selectedStart,
                  items: _map.paths
                      .map(
                        (node) => DropdownMenuItem<String>(
                          value: node.id,
                          child: Text('Node ${node.id}'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedStart = val);
                  },
                ),
                const SizedBox(width: 16),
                const Text('To:'),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _selectedEnd,
                  items: _map.paths
                      .map(
                        (node) => DropdownMenuItem<String>(
                          value: node.id,
                          child: Text('Node ${node.id}'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedEnd = val);
                  },
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () {
                    if (_selectedStart != null && _selectedEnd != null) {
                      _sendNavigationData(_selectedStart!, _selectedEnd!);
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Turn-by-Turn Directions'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: _directions.map((d) => Text(d)).toList(),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    }
                  },
                  child: const Text('Navigate'),
                ),
              ],
            ),
          ),
          if (_directions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Directions:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ..._directions.map((d) => Text(d)).toList(),
                ],
              ),
            ),
          Expanded(
            child: Container(
              color: Colors.black, // Better background for AR view
              child: WebViewWidget(
                controller: _controller,
              ),
            ),
          ),
        ],
      ),
    );
  }
} 