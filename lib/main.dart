import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:get/get.dart';
import 'package:threejs_flutter_webview/views/splash/splash_screen.dart';
import 'viewmodels/navigation_viewmodel.dart';
import 'views/qr_scan/qr_scanner_view.dart';
import 'views/map_camera_view.dart';
import 'services/tts_service.dart';
import 'services/speech_service.dart';
import 'services/http_service.dart';

void main() {
  // Initialize GetX services
  Get.put(TTSService());
  Get.put(SpeechService());
  Get.put(HttpService());
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationViewModel()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MVVM Navigation Demo',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: SplashScreenRouter(),
    );
  }
}

class SplashScreenRouter extends StatefulWidget {
  const SplashScreenRouter({super.key});
  @override
  State<SplashScreenRouter> createState() => _SplashScreenRouterState();
}

class _SplashScreenRouterState extends State<SplashScreenRouter> {
  bool showMap = false;
  bool splashDone = false;

  @override
  void initState() {
    super.initState();
    // Simulate splash screen delay
    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        splashDone = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!splashDone) {
      return const SplashScreen();
    }
    return showMap
        ? Scaffold(
            body: Stack(
              children: [
                const MapCameraView(),
                Positioned(
                  top: 40,
                  right: 20,
                  child: FloatingActionButton.extended(
                    onPressed: () => setState(() => showMap = false),
                    label: const Text('Back to QR'),
                    icon: const Icon(Icons.qr_code),
                  ),
                ),
              ],
            ),
          )
        : QRScannerView(
            onProceed: () => setState(() => showMap = true),
          );
  }
}
