import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../presentation/providers/machine_provider.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final _ctrl = MobileScannerController(
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _scanned  = false;
  bool _scanning = true;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_scanned || !_scanning) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    setState(() { _scanned = true; _scanning = false; });
    await _ctrl.stop();

    final qrCode = barcode.rawValue!;
    _lookupMachine(qrCode);
  }

  Future<void> _lookupMachine(String qrCode) async {
    final result = await ref
        .read(getMachineByQrUseCaseProvider)
        .call(qrCode);

    result.fold(
      (failure) => setState(() { _error = failure.message; _scanned = false; }),
      (machine) {
        if (machine == null) {
          setState(() {
            _error = 'No machine found for QR: $qrCode';
            _scanned = false;
          });
        } else {
          context.go('${RouteNames.machines}/${machine.id}');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // ── Camera ─────────────────────────────────────────────
            MobileScanner(
              controller: _ctrl,
              onDetect: _onDetect,
            ),

            // ── Overlay ────────────────────────────────────────────
            SafeArea(
              child: Column(
                children: [
                  // App bar
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white, size: 28),
                        ),
                        const Spacer(),
                        Text('SCAN QR CODE',
                            style: AppTextStyles.titleLarge
                                .copyWith(color: Colors.white, letterSpacing: 2)),
                        const Spacer(),
                        // Torch toggle
                        IconButton(
                          onPressed: () => _ctrl.toggleTorch(),
                          icon: const Icon(Icons.flashlight_on_rounded,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // ── Scan frame ─────────────────────────────────
                  _ScanFrame(scanning: _scanning),

                  const SizedBox(height: 30),

                  if (_error != null)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.critical.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.critical.withOpacity(0.5)),
                      ),
                      child: Text(_error!,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.critical)),
                    )
                  else
                    Text(
                      _scanned
                          ? 'Looking up machine…'
                          : 'Point camera at machine QR code',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),

                  const Spacer(),

                  // Retry button after error
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 40),
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          setState(() {
                            _error   = null;
                            _scanned = false;
                            _scanning = true;
                          });
                          await _ctrl.start();
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Try Again'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.background,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      );
}

// ── Animated scan frame ───────────────────────────────────────────────
class _ScanFrame extends StatefulWidget {
  final bool scanning;
  const _ScanFrame({required this.scanning});
  @override
  State<_ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<_ScanFrame>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: -1, end: 1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 240,
        height: 240,
        child: Stack(
          children: [
            // Corner brackets
            CustomPaint(painter: _FramePainter(), size: const Size(240, 240)),
            // Scan line
            if (widget.scanning)
              AnimatedBuilder(
                animation: _anim,
                builder: (_, __) => Positioned(
                  top: 120 + _anim.value * 100,
                  left: 20,
                  right: 20,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          AppColors.primary,
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.5),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const len = 30.0;
    const sw  = 3.0;
    const r   = 6.0;
    final p   = Paint()
      ..color       = AppColors.primary
      ..strokeWidth = sw
      ..style       = PaintingStyle.stroke
      ..strokeCap   = StrokeCap.round;

    // TL
    canvas.drawLine(Offset(r, 0), Offset(len, 0), p);
    canvas.drawLine(Offset(0, r), Offset(0, len), p);
    // TR
    canvas.drawLine(Offset(size.width - len, 0), Offset(size.width - r, 0), p);
    canvas.drawLine(Offset(size.width, r), Offset(size.width, len), p);
    // BL
    canvas.drawLine(Offset(0, size.height - len), Offset(0, size.height - r), p);
    canvas.drawLine(Offset(r, size.height), Offset(len, size.height), p);
    // BR
    canvas.drawLine(
        Offset(size.width, size.height - len), Offset(size.width, size.height - r), p);
    canvas.drawLine(
        Offset(size.width - len, size.height), Offset(size.width - r, size.height), p);
  }

  @override
  bool shouldRepaint(_) => false;
}
