import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../services/url_scanner_service.dart';
import 'scan_results_screen.dart';

class QrScannerScreen extends StatefulWidget {
  final bool isActive;
  const QrScannerScreen({super.key, this.isActive = true});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  bool _isScanning = false;
  final MobileScannerController _controller = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.normal,
  );

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      _startCamera();
    }
  }

  @override
  void didUpdateWidget(QrScannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _startCamera();
    } else if (!widget.isActive && oldWidget.isActive) {
      _stopCamera();
    }
  }

  Future<void> _startCamera() async {
    try {
      await _controller.start();
    } catch (e) {
      debugPrint('Failed to start scanner: $e');
    }
  }

  Future<void> _stopCamera() async {
    await _controller.stop();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isScanning) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      String? code = barcodes.first.rawValue;
      if (code != null) {
        // Normalize code: treat plain domains as URLs
        if (!code.contains('://') && (code.contains('.') || code.contains('localhost'))) {
          code = 'https://$code';
        }

        setState(() => _isScanning = true);
        _stopCamera();

        // Show loading
        _showLoadingOverlay();

        try {
          final result = await UrlScannerService.scanUrl(code);
          if (!mounted) return;

          Navigator.pop(context); // Remove loading
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ScanResultsScreen(result: result),
            ),
          ).then((_) {
            // CRITICAL: Check if we are still the active tab before restarting
            if (mounted && widget.isActive) {
              setState(() => _isScanning = false);
              _startCamera();
            }
          });
        } catch (e) {
          if (mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error analyzing code: $e'),
                backgroundColor: Colors.redAccent,
              ),
            );
            setState(() => _isScanning = false);
            if (widget.isActive) _startCamera();
          }
        }
      }
    }
  }

  void _showLoadingOverlay() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: const Color(0xFF171F33),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const CircularProgressIndicator(color: Color(0xFF4EDEA3)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Explicitly stop the camera before disposing the controller to sever native links
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          // HUD Overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white24, width: 2),
              ),
              child: Center(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFF4EDEA3), width: 4),
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
          ),
          // Top Controls
          Positioned(
            top: 64,
            left: 24,
            right: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'SCAN QR CODE',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: Colors.white,
                  ),
                ),
                IconButton(
                  onPressed: () => _controller.toggleTorch(),
                  icon: const Icon(Symbols.flashlight_on_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
          // Bottom Hint
          Positioned(
            bottom: 64,
            left: 48,
            right: 48,
            child: Text(
              'Align the QR code within the frame to start the security analysis',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.white70,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
