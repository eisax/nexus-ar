import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:getwidget/components/button/gf_button.dart';
import 'package:getwidget/shape/gf_button_shape.dart';
import 'package:getwidget/types/gf_button_type.dart';
import 'package:threejs_flutter_webview/util/dimensions.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import '../models/poi.dart';
import '../controllers/voice_navigation_controller.dart';
import 'dart:convert';
import 'dart:async';

class NavigationView extends StatefulWidget {
  final POI poi;
  final double? distance;
  final Duration? duration;
  final Map<String, dynamic> navData;
  const NavigationView({
    required this.poi,
    this.distance,
    this.duration,
    required this.navData,
    super.key,
  });

  @override
  State<NavigationView> createState() => _NavigationViewState();
}

class _NavigationViewState extends State<NavigationView> {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  List<CameraDescription>? _cameras;
  bool _isDisposed = false;
  
  // Voice navigation controller
  late VoiceNavigationController _voiceController;

  // Search bar controller
  final TextEditingController _searchController = TextEditingController();
  
  // Sensor data
  double _compassHeading = 0.0;
  double _gyroX = 0.0;
  double _gyroY = 0.0;
  double _gyroZ = 0.0;
  double _userLatitude = 0.0;
  double _userLongitude = 0.0;
  double _userAltitude = 0.0;

  // AR positioning
  double _arOffsetX = 0.0;
  double _arOffsetY = 0.0;
  double _arOffsetZ = 0.0;

  // Stream subscriptions
  StreamSubscription<CompassEvent>? _compassSubscription;
  StreamSubscription<GyroscopeEvent>? _gyroSubscription;
  StreamSubscription<Position>? _locationSubscription;

  // WebView controller - make it late initialized
  late WebViewController _webViewController;

  @override
  void initState() {
    super.initState();
    _voiceController = Get.put(VoiceNavigationController());
    _initializeWebView();
    _initializeCamera();
    _initializeSensors();
    _getInitialLocation();

    // Listen to recognized text and update search bar
    ever<String>(_voiceController.lastRecognizedText.obs, (text) {
      if (text.isNotEmpty) {
        _searchController.text = text;
      }
    });
  }

  void _initializeWebView() {
    _webViewController = WebViewController();
    _webViewController
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) {
            print('NavigationView: WebView page finished loading');
            // Wait a bit for JavaScript to be ready
            Future.delayed(const Duration(milliseconds: 500), () {
              _webViewController.runJavaScript(
                'window.renderNavigationPath(${jsonEncode(widget.navData)})',
              );
              // Send initial sensor data
              _updateARSensors();
            });
          },
          onWebResourceError: (error) {
            debugPrint('NavigationView WebView error: \\${error.description}');
          },
        ),
      );

    // Load HTML content from assets
    _loadHtmlContent(_webViewController);
  }

  Future<void> _initializeCamera() async {
    // Request camera permission
    final status = await Permission.camera.request();
    if (status != PermissionStatus.granted) {
      print('Camera permission denied');
      return;
    }

    try {
      // Get available cameras
      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        print('No cameras available');
        return;
      }

      // Use the back camera
      final backCamera = _cameras!.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras!.first,
      );

      // Initialize camera controller
      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.bgra8888,
      );

      await _cameraController!.initialize();

      // Start camera preview
      await _cameraController!.startImageStream((image) {
        // Optional: Process camera frames here if needed
      });

      if (mounted && !_isDisposed) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  Future<void> _initializeSensors() async {
    // Initialize compass
    _compassSubscription = FlutterCompass.events?.listen((event) {
      if (_isDisposed) return;
      if (event.heading != null) {
        setState(() {
          _compassHeading = event.heading!;
        });
        _updateARSensors();
      }
    });

    // Initialize gyroscope
    _gyroSubscription = gyroscopeEvents.listen((GyroscopeEvent event) {
      if (_isDisposed) return;
      setState(() {
        _gyroX = event.x;
        _gyroY = event.y;
        _gyroZ = event.z;
      });
      _updateARSensors();
    });
  }

  Future<void> _getInitialLocation() async {
    try {
      // Check location permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('Location permission denied');
          return;
        }
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (!_isDisposed) {
        setState(() {
          _userLatitude = position.latitude;
          _userLongitude = position.longitude;
          _userAltitude = position.altitude;
        });
      }

      // Start location updates
      _locationSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 1, // Update every 1 meter
        ),
      ).listen((Position position) {
        if (_isDisposed) return;
        setState(() {
          _userLatitude = position.latitude;
          _userLongitude = position.longitude;
          _userAltitude = position.altitude;
        });
        _updateARSensors();
      });
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  void _updateARSensors() {
    if (_isDisposed) return;

    try {
      final sensorData = {
        'compass': _compassHeading,
        'gyro': {'x': _gyroX, 'y': _gyroY, 'z': _gyroZ},
        'location': {
          'latitude': _userLatitude,
          'longitude': _userLongitude,
          'altitude': _userAltitude,
        },
        'arOffset': {'x': _arOffsetX, 'y': _arOffsetY, 'z': _arOffsetZ},
      };

      _webViewController.runJavaScript(
        'if (typeof window.updateARSensors === "function") { window.updateARSensors(${jsonEncode(sensorData)}); }',
      );
    } catch (e) {
      print('Error updating AR sensors: $e');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _cameraController?.stopImageStream();
    _cameraController?.dispose();
    _compassSubscription?.cancel();
    _gyroSubscription?.cancel();
    _locationSubscription?.cancel();
    super.dispose();
  }

  Future<void> _switchCamera() async {
    if (_isDisposed || _cameras == null || _cameras!.length < 2) return;

    final currentCamera = _cameraController?.description;
    final newCamera = _cameras!.firstWhere(
      (camera) => camera.lensDirection != currentCamera?.lensDirection,
      orElse: () => _cameras!.first,
    );

    await _cameraController?.dispose();

    _cameraController = CameraController(
      newCamera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.bgra8888,
    );

    await _cameraController!.initialize();
    await _cameraController!.startImageStream((image) {
      // Optional: Process camera frames here if needed
    });

    if (!_isDisposed) {
      setState(() {});
    }
  }

  Future<void> _loadHtmlContent(WebViewController controller) async {
    try {
      String fileHtml = await rootBundle.loadString('assets/three_scene.html');
      print(
        'NavigationView: HTML loaded successfully, length: ${fileHtml.length}',
      );
      await controller.clearCache();
      await controller.loadHtmlString(fileHtml);
    } catch (e) {
      print('NavigationView: Error loading HTML: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Camera widget as background
          if (_isCameraInitialized && _cameraController != null)
            Positioned.fill(child: CameraPreview(_cameraController!))
          else
            Positioned.fill(
              child: Container(
                color: Colors.black,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),
          // Transparent WebView overlay
          Positioned.fill(child: WebViewWidget(controller: _webViewController)),
          // Top Back Button
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: CircleAvatar(
                  backgroundColor: Colors.white.withOpacity(0.8),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ),
          ),
          // Voice Navigation Status Overlay
          Obx(() => _voiceController.isListening || _voiceController.isProcessing
            ? Positioned(
                top: 100,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _voiceController.isListening 
                              ? Icons.mic 
                              : Icons.sync,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _voiceController.isListening 
                              ? 'Listening...' 
                              : 'Processing...',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      if (_voiceController.lastRecognizedText.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'You said: "${_voiceController.lastRecognizedText}"',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      if (_voiceController.lastResponseText.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Response: "${_voiceController.lastResponseText}"',
                          style: const TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            : const SizedBox.shrink()),
          // Bottom Search Bar
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              child: Container(
                width: MediaQuery.sizeOf(context).width * 0.9,
                decoration: BoxDecoration(
                  color: Color(0xFFF8F8F8),
                  borderRadius: BorderRadius.circular(20),
                ),
                height: 74,

                child: Padding(
                  padding: EdgeInsets.all(Dimensions.paddingSizeDefault),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Container(
                          height: 41,
                          padding: EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Color(0xFFFDB623),
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(4),
                              bottomRight: Radius.circular(12),
                              topLeft: Radius.circular(4),
                              topRight: Radius.circular(12),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  decoration: InputDecoration(
                                    hintText: 'Search destination...',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                      borderSide: BorderSide.none,
                                    ),
                                    hintStyle: TextStyle(
                                      color: Colors.grey.withOpacity(0.5),
                                    ),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 0,
                                      horizontal: 16,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 60,
                                height: 41,
                                child: GFButton(
                                  onPressed: () {
                                    // Perform search logic here
                                    //   Navigator.pop(context, true);
                                    _searchController.text = '';
                                  },
                                  text: 'Search',
                                  type: GFButtonType.solid,
                                  textColor: Colors.white,
                                  color: Colors.transparent,
                                  blockButton: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 16),
                      Obx(() => SizedBox(
                        width: 38,
                        height: 38,
                        child: GFButton(
                          onPressed: () {
                            _voiceController.handleFilterButtonPress();
                          },
                          icon: Stack(
                            alignment: Alignment.topRight,
                            children: [
                              Icon(
                                Icons.mic,
                                color: _voiceController.isListening ? Colors.red : Color(0xFFFDB623),
                              ),
                              Positioned(
                                right: 0,
                                top: 0,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Color(0xFFFDB623), width: 1),
                                  ),
                                  padding: const EdgeInsets.all(1),
                                  child: Icon(
                                    Icons.filter_alt,
                                    size: 12,
                                    color: Color(0xFFFDB623),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          type: GFButtonType.solid,
                          color: _voiceController.isListening
                              ? Colors.red.withOpacity(0.1)
                              : Colors.transparent,
                          text: null,
                          borderSide: BorderSide(
                            color: _voiceController.isListening ? Colors.red : Color(0xFFFDB623),
                            width: 1,
                          ),
                          shape: GFButtonShape.pills,
                          blockButton: false,
                        ),
                      )),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
