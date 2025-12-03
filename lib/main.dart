import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

void main() {
  // Chỉnh thanh trạng thái trong suốt cho đẹp
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const CitadelApp());
}

class CitadelApp extends StatelessWidget {
  const CitadelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Tắt chữ Debug xấu xí
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(primary: Color(0xFF00FF88)), // Màu xanh Citadel
      ),
      home: const ScanScreen(),
    );
  }
}

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  late MobileScannerController controller;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Cấu hình Camera: Tắt tự động lấy nét liên tục để tiết kiệm pin, chỉ lấy nét khi cần
    controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates, // Chống spam
      returnImage: false,
      torchEnabled: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. Màn hình Camera Full
          MobileScanner(
            controller: controller,
            onDetect: (capture) => _handleQr(capture),
          ),

          // 2. Lớp phủ mờ (Overlay) cho ngầu
          _buildOverlay(),

          // 3. Nút Flash (Góc dưới)
          Positioned(
            bottom: 60, left: 0, right: 0,
            child: Center(
              child: IconButton(
                onPressed: () => controller.toggleTorch(),
                icon: ValueListenableBuilder(
                  valueListenable: controller.torchState,
                  builder: (context, state, child) {
                    return Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: state == TorchState.on ? Colors.white : Colors.white24,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        state == TorchState.on ? Icons.flash_on : Icons.flash_off,
                        color: state == TorchState.on ? Colors.black : Colors.white,
                        size: 30,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Vẽ cái khung xanh xanh
  Widget _buildOverlay() {
    return Container(
      decoration: ShapeDecoration(
        shape: QrScannerOverlayShape(
          borderColor: const Color(0xFF00FF88), // Màu xanh Hacker
          borderRadius: 20,
          borderLength: 40,
          borderWidth: 10,
          cutOutSize: 300, // Kích thước khung quét
        ),
      ),
    );
  }

  // Xử lý khi quét được
  void _handleQr(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final List<Barcode> barcodes = capture.barcodes;
    
    for (final barcode in barcodes) {
      final code = barcode.rawValue;
      if (code != null) {
        setState(() => _isProcessing = true);
        
        // Rung cái bíp
        if (await Vibration.hasVibrator() ?? false) {
          Vibration.vibrate(duration: 100); 
        }

        // --- LOGIC CITADEL ---
        if (code.contains('192.168.') || code.contains('?otp=')) {
          // Link Server -> Mở luôn
          _launchURL(code);
        } else {
          // Text thường -> Copy
          await Clipboard.setData(ClipboardData(text: code));
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Đã copy: $code"), 
                backgroundColor: const Color(0xFF00FF88),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          // Đợi 2s rồi quét tiếp
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) setState(() => _isProcessing = false);
        }
        break; 
      }
    }
  }

  void _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        // Tự thoát app sau khi mở trình duyệt (để đỡ tốn RAM)
        SystemNavigator.pop();
      }
    } catch (e) {
      setState(() => _isProcessing = false);
    }
  }
}

// Class vẽ khung (Custom Shape)
class QrScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;

  QrScannerOverlayShape({
    this.borderColor = Colors.red,
    this.borderWidth = 10.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 10,
    this.borderLength = 40,
    this.cutOutSize = 250,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(getOuterPath(rect), Offset.zero);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    Path getLeftTopPath(Rect rect) {
      return Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top);
    }
    return getLeftTopPath(rect)
      ..addRect(
        Rect.fromCenter(
          center: rect.center,
          width: cutOutSize,
          height: cutOutSize,
        ),
      );
  }

  @override
  void paint(Canvas canvas, Rect rect, TextDirection? textDirection) {
    final width = rect.width;
    final height = rect.height;
    final borderOffset = borderWidth / 2;
    final _cutOutSize = cutOutSize;
    final _borderLength = borderLength;
    final _borderRadius = borderRadius;

    final backgroundPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final boxPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.fill;

    final cutOutRect = Rect.fromCenter(
      center: rect.center,
      width: _cutOutSize,
      height: _cutOutSize,
    );

    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(rect),
        Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              cutOutRect,
              Radius.circular(_borderRadius),
            ),
          ),
      ),
      backgroundPaint,
    );

    final borderPath = Path();
    // Vẽ 4 góc (thủ công cho đẹp)
    // Góc Trái Trên
    borderPath.moveTo(cutOutRect.left, cutOutRect.top + _borderLength);
    borderPath.lineTo(cutOutRect.left, cutOutRect.top + _borderRadius);
    borderPath.quadraticBezierTo(cutOutRect.left, cutOutRect.top, cutOutRect.left + _borderRadius, cutOutRect.top);
    borderPath.lineTo(cutOutRect.left + _borderLength, cutOutRect.top);
    
    // Góc Phải Trên
    borderPath.moveTo(cutOutRect.right - _borderLength, cutOutRect.top);
    borderPath.lineTo(cutOutRect.right - _borderRadius, cutOutRect.top);
    borderPath.quadraticBezierTo(cutOutRect.right, cutOutRect.top, cutOutRect.right, cutOutRect.top + _borderRadius);
    borderPath.lineTo(cutOutRect.right, cutOutRect.top + _borderLength);

    // Góc Phải Dưới
    borderPath.moveTo(cutOutRect.right, cutOutRect.bottom - _borderLength);
    borderPath.lineTo(cutOutRect.right, cutOutRect.bottom - _borderRadius);
    borderPath.quadraticBezierTo(cutOutRect.right, cutOutRect.bottom, cutOutRect.right - _borderRadius, cutOutRect.bottom);
    borderPath.lineTo(cutOutRect.right - _borderLength, cutOutRect.bottom);

    // Góc Trái Dưới
    borderPath.moveTo(cutOutRect.left + _borderLength, cutOutRect.bottom);
    borderPath.lineTo(cutOutRect.left + _borderRadius, cutOutRect.bottom);
    borderPath.quadraticBezierTo(cutOutRect.left, cutOutRect.bottom, cutOutRect.left, cutOutRect.bottom - _borderRadius);
    borderPath.lineTo(cutOutRect.left, cutOutRect.bottom - _borderLength);

    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  ShapeBorder scale(double t) => QrScannerOverlayShape(
    borderColor: borderColor,
    borderWidth: borderWidth * t,
    overlayColor: overlayColor,
  );
}