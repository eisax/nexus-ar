import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:getwidget/getwidget.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:threejs_flutter_webview/views/qr_scan/widget/camera_overlay.dart';
import '../../widgets/map_preview_bottom_sheet.dart';

class QRScannerView extends StatefulWidget {
  final VoidCallback onProceed;
  const QRScannerView({required this.onProceed, super.key});

  @override
  State<QRScannerView> createState() => _QRScannerViewState();
}

class _QRScannerViewState extends State<QRScannerView>
    with TickerProviderStateMixin {
  bool scanned = false;
  MobileScannerController controller = MobileScannerController();
  late AnimationController _modalController;
  late Animation<double> _modalAnimation;

  @override
  void initState() {
    super.initState();
    _modalController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _modalAnimation = CurvedAnimation(
      parent: _modalController,
      curve: Curves.easeOutBack,
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (scanned) return;
    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      setState(() => scanned = true);
      controller.stop();
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) {
          _modalController.reset();
          _modalController.forward();
          return GFAnimation(
            controller: _modalController,
            scaleAnimation: _modalAnimation,
            type: GFAnimationType.scaleTransition,
            child: MapPreviewBottomSheet(
              onProceed: (venue) {
                Navigator.pop(context);
                widget.onProceed();
              },
            ),
          );
        },
      );
    }
  }

  @override
  void dispose() {
    controller.dispose();
    _modalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                MobileScanner(controller: controller, onDetect: _onDetect),
                Positioned(
                  child: Builder(
                    builder: (context) {
                      final width = MediaQuery.of(context).size.width;
                      return scanned
                          ? SizedBox.shrink()
                          : QRScannerOverlay(
                              scanAreaRadius: 20,
                              overlayColour: Colors.black.withOpacity(0.5),
                              lineColor: Color(0xffFDB623),
                              scanAreaHeight: width * 0.75,
                              scanAreaWidth: width * 0.75,
                            );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
