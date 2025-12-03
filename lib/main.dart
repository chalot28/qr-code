import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Thanh trạng thái trong suốt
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
      debugShowCheckedModeBanner: false,
      // THEME TỐI GIẢN (Monochrome)
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Colors.white, // Màu chính là Trắng
          secondary: Colors.grey,
        ),
        dialogBackgroundColor: const Color(0xFF1E1E1E), // Màu nền Dialog xám đậm dịu mắt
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
    controller = MobileScannerController(
      // SỬA LOGIC: Cho phép quét lặp lại (normal) nhưng có độ trễ 500ms
      detectionSpeed: DetectionSpeed.normal,
      detectionTimeoutMs: 500,
      returnImage: false,
      torchEnabled: false,
      autoStart: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. Camera
          MobileScanner(
            controller: controller,
            onDetect: _handleQr,
          ),

          // 2. Khung viền Trắng tối giản
          _buildOverlay(),

          // 3. Nút Flash (Góc dưới)
          Positioned(
            bottom: 80, left: 0, right: 0,
            child: Center(
              child: IconButton(
                onPressed: () => controller.toggleTorch(),
                icon: ValueListenableBuilder(
                  valueListenable: controller.torchState,
                  builder: (context, state, child) {
                    // Nút thiết kế phẳng, đơn giản
                    bool isOn = state == TorchState.on;
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isOn ? Colors.white : Colors.black54,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Icon(
                        isOn ? Icons.flash_on : Icons.flash_off,
                        color: isOn ? Colors.black : Colors.white,
                        size: 26,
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

  Widget _buildOverlay() {
    return Container(
      decoration: ShapeDecoration(
        shape: QrScannerOverlayShape(
          borderColor: Colors.white, // Viền màu trắng sang trọng
          borderRadius: 12,          // Bo góc nhẹ
          borderLength: 30,          // Viền ngắn lại chút cho tinh tế
          borderWidth: 6,            // Viền mỏng hơn
          cutOutSize: 280,
          overlayColor: Colors.black.withOpacity(0.6), // Nền tối hơn chút
        ),
      ),
    );
  }

  void _handleQr(BarcodeCapture capture) async {
    if (_isProcessing) return; // Nếu đang hiện bảng thì thôi

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? code = barcode.rawValue;

      if (code != null && code.isNotEmpty) {
        setState(() => _isProcessing = true);

        // Rung rất nhẹ (Tick)
        if (await Vibration.hasVibrator() ?? false) {
          Vibration.vibrate(duration: 50);
        }

        bool isUrl = code.startsWith('http://') || code.startsWith('https://');

        if (isUrl) {
          if (mounted) _showLinkConfirmDialog(code);
        } else {
          if (mounted) _showTextResultDialog(code);
        }
        break;
      }
    }
  }

  // --- DIALOG TỐI GIẢN ---
  void _showLinkConfirmDialog(String url) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), // Bo góc vuông hơn
        title: const Text("Mở liên kết?", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(url, style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Mở khóa quét ngay sau khi đóng
              Future.delayed(const Duration(milliseconds: 300), () {
                if (mounted) setState(() => _isProcessing = false);
              });
            },
            // Màu chữ xám (Trung tính)
            child: const Text("Hủy", style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _launchURL(url);
            },
            // Màu chữ trắng (Nổi bật nhưng không chói)
            child: const Text("Truy cập", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showTextResultDialog(String text) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text("Kết quả", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        content: SelectableText(text, style: const TextStyle(color: Colors.white70, fontSize: 15)),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Đã sao chép"),
                  duration: Duration(seconds: 1),
                  backgroundColor: Colors.white24, // Thông báo màu tối
                ),
              );
            },
            child: const Text("Sao chép", style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Future.delayed(const Duration(milliseconds: 300), () {
                if (mounted) setState(() => _isProcessing = false);
              });
            },
            child: const Text("Đóng", style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  void _launchURL(String urlString) async {
    try {
      final Uri url = Uri.parse(urlString);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      // Bỏ qua lỗi
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}

// Giữ nguyên Class vẽ khung nhưng đổi mặc định thành màu trắng
class QrScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;

  QrScannerOverlayShape({
    this.borderColor = Colors.white, // Mặc định trắng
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
      ..addRect(Rect.fromCenter(center: rect.center, width: cutOutSize, height: cutOutSize));
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    // ..strokeCap = StrokeCap.round; // Bo tròn đầu nét vẽ cho mềm

    final boxPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final cutOutRect = Rect.fromCenter(
      center: rect.center,
      width: cutOutSize,
      height: cutOutSize,
    );

    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(rect),
        Path()..addRRect(RRect.fromRectAndRadius(cutOutRect, Radius.circular(borderRadius))),
      ),
      boxPaint,
    );

    final path = Path();
    // Vẽ 4 góc (Code rút gọn)
    path.moveTo(cutOutRect.left, cutOutRect.top + borderLength);
    path.lineTo(cutOutRect.left, cutOutRect.top + borderRadius);
    path.quadraticBezierTo(cutOutRect.left, cutOutRect.top, cutOutRect.left + borderRadius, cutOutRect.top);
    path.lineTo(cutOutRect.left + borderLength, cutOutRect.top);

    path.moveTo(cutOutRect.right - borderLength, cutOutRect.top);
    path.lineTo(cutOutRect.right - borderRadius, cutOutRect.top);
    path.quadraticBezierTo(cutOutRect.right, cutOutRect.top, cutOutRect.right, cutOutRect.top + borderRadius);
    path.lineTo(cutOutRect.right, cutOutRect.top + borderLength);

    path.moveTo(cutOutRect.right, cutOutRect.bottom - borderLength);
    path.lineTo(cutOutRect.right, cutOutRect.bottom - borderRadius);
    path.quadraticBezierTo(cutOutRect.right, cutOutRect.bottom, cutOutRect.right - borderRadius, cutOutRect.bottom);
    path.lineTo(cutOutRect.right - borderLength, cutOutRect.bottom);

    path.moveTo(cutOutRect.left + borderLength, cutOutRect.bottom);
    path.lineTo(cutOutRect.left + borderRadius, cutOutRect.bottom);
    path.quadraticBezierTo(cutOutRect.left, cutOutRect.bottom, cutOutRect.left, cutOutRect.bottom - borderRadius);
    path.lineTo(cutOutRect.left, cutOutRect.bottom - borderLength);

    canvas.drawPath(path, borderPaint);
  }

  @override
  ShapeBorder scale(double t) => QrScannerOverlayShape(
    borderColor: borderColor,
    borderWidth: borderWidth * t,
    overlayColor: overlayColor,
  );
}