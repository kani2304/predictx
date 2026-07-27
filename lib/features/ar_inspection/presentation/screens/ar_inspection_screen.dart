import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../machines/domain/entities/machine_entity.dart';
import '../../../machines/presentation/widgets/machine_status_badge.dart';
import '../providers/ar_provider.dart';
import '../widgets/ar_overlay_panel.dart';

// ── Model URLs from Google Drive ───────────────────────────────────────
String _modelAsset(MachineType type) {
  switch (type) {
    case MachineType.motor:      return 'assets/models/motor.glb';
    case MachineType.pump:       return 'assets/models/pump.glb';
    case MachineType.compressor: return 'assets/models/compressor.glb';
    case MachineType.conveyor:   return 'assets/models/conveyor.glb';
    case MachineType.generator:  return 'assets/models/generator.glb';
    case MachineType.lathe:      return 'assets/models/lathe.glb';
    case MachineType.milling:    return 'assets/models/milling.glb';
    case MachineType.drilling:   return 'assets/models/drilling.glb';
  }
}

// ── Part annotations per machine ───────────────────────────────────────
List<_PartLabel> _partLabels(MachineType type) {
  switch (type) {
    case MachineType.motor:
      return [
        _PartLabel('Rotor', const Offset(0.22, 0.38)),
        _PartLabel('Stator', const Offset(0.68, 0.42)),
        _PartLabel('Bearing', const Offset(0.22, 0.65)),
      ];
    case MachineType.pump:
      return [
        _PartLabel('Impeller', const Offset(0.22, 0.40)),
        _PartLabel('Casing', const Offset(0.68, 0.38)),
        _PartLabel('Shaft Seal', const Offset(0.22, 0.65)),
      ];
    case MachineType.compressor:
      return [
        _PartLabel('Piston', const Offset(0.22, 0.36)),
        _PartLabel('Cylinder', const Offset(0.68, 0.40)),
        _PartLabel('Crankshaft', const Offset(0.22, 0.65)),
      ];
    case MachineType.conveyor:
      return [
        _PartLabel('Drive Roller', const Offset(0.22, 0.42)),
        _PartLabel('Belt', const Offset(0.22, 0.32)),
        _PartLabel('Idler Roller', const Offset(0.68, 0.42)),
      ];
    case MachineType.generator:
      return [
        _PartLabel('Alternator', const Offset(0.22, 0.38)),
        _PartLabel('Fuel System', const Offset(0.68, 0.42)),
        _PartLabel('Controls', const Offset(0.22, 0.65)),
      ];
    case MachineType.lathe:
      return [
        _PartLabel('Headstock', const Offset(0.22, 0.40)),
        _PartLabel('Tailstock', const Offset(0.68, 0.40)),
        _PartLabel('Tool Rest', const Offset(0.22, 0.65)),
      ];
    case MachineType.milling:
      return [
        _PartLabel('Spindle', const Offset(0.22, 0.30)),
        _PartLabel('Work Table', const Offset(0.68, 0.55)),
        _PartLabel('Cutter', const Offset(0.22, 0.50)),
      ];
    case MachineType.drilling:
      return [
        _PartLabel('Chuck', const Offset(0.22, 0.28)),
        _PartLabel('Column', const Offset(0.22, 0.55)),
        _PartLabel('Base Plate', const Offset(0.68, 0.70)),
      ];
  }
}

class _PartLabel {
  final String name;
  final Offset position;
  const _PartLabel(this.name, this.position);
}

// ── Main screen ────────────────────────────────────────────────────────
class ArInspectionScreen extends ConsumerStatefulWidget {
  final String? machineId;
  const ArInspectionScreen({super.key, this.machineId});

  @override
  ConsumerState<ArInspectionScreen> createState() => _ArInspectionScreenState();
}

class _ArInspectionScreenState extends ConsumerState<ArInspectionScreen>
    with TickerProviderStateMixin {
  final MobileScannerController _scanCtrl = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  late AnimationController _scanLineCtrl;
  late AnimationController _pulseCtrl;
  late Animation<double> _scanLineAnim;
  late Animation<double> _pulseAnim;

  bool _torchOn = false;
  bool _didAutoLoad = false;
  bool _showDetails = false;
  bool _modelLoaded = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    _scanLineCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _scanLineAnim = Tween<double>(begin: 0.05, end: 0.9)
        .animate(CurvedAnimation(parent: _scanLineCtrl, curve: Curves.easeInOut));

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.6, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didAutoLoad && widget.machineId != null) {
      _didAutoLoad = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(arMachineResolverProvider).resolveQrCode(widget.machineId!);
      });
    }
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    _scanLineCtrl.dispose();
    _pulseCtrl.dispose();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  void _onQrDetected(BarcodeCapture capture) {
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _showDetails = false;
      _modelLoaded = false;
    });
    ref.read(arMachineResolverProvider).resolveQrCode(code);
  }

  void _resetScan() {
    ref.read(arScanResultProvider.notifier).state = null;
    ref.read(arErrorProvider.notifier).state = null;
    setState(() {
      _showDetails = false;
      _modelLoaded = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scanResult = ref.watch(arScanResultProvider);
    final isLoading = ref.watch(arLoadingProvider);
    final error = ref.watch(arErrorProvider);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Camera feed ─────────────────────────────────────────
          SizedBox.expand(
            child: MobileScanner(
              controller: _scanCtrl,
              onDetect: _onQrDetected,
            ),
          ),

          // ── Scan viewfinder ─────────────────────────────────────
          if (scanResult == null && !isLoading)
            _buildViewfinder(size),

          // ── Loading ─────────────────────────────────────────────
          if (isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(AppColors.primary)),
                    SizedBox(height: 16),
                    Text('Identifying machine...',
                        style: TextStyle(color: Colors.white, fontSize: 14)),
                  ],
                ),
              ),
            ),

          // ── Error ───────────────────────────────────────────────
          if (error != null && !isLoading)
            Positioned(
              bottom: 120, left: 20, right: 20,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade900.withOpacity(0.92),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Icon(Icons.error_outline, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text('Scan Error',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 6),
                    Text(error,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: _resetScan,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('Try Again',
                            style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── AR content ──────────────────────────────────────────
          if (scanResult != null && !isLoading)
            _buildArContent(scanResult, size),

          // ── Top bar ─────────────────────────────────────────────
          _buildTopBar(scanResult != null),
        ],
      ),
    );
  }

  Widget _buildArContent(dynamic scanResult, Size size) {
    final labels = _partLabels(scanResult.machine.type);

    return Stack(
      children: [
        // Subtle overlay
        Container(color: Colors.black.withOpacity(0.25)),

        // AR grid
        CustomPaint(size: size, painter: _GridPainter()),

        // 3D Model viewer
        Positioned(
          top: 80, left: 0, right: 0,
          height: size.height * 0.52,
          child: Stack(
            children: [
              // 3D Model viewer
              ModelViewer(
                src: _modelAsset(scanResult.machine.type),
                alt: scanResult.machine.name,
                ar: false,
                autoRotate: true,
                autoRotateDelay: 500,
                cameraControls: true,
                backgroundColor: Colors.transparent,
              ),

              // Loading placeholder
              if (!_modelLoaded)
                Container(
                  color: Colors.black54,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: _pulseAnim,
                          builder: (_, __) => Opacity(
                            opacity: _pulseAnim.value,
                            child: Text(
                              scanResult.machine.type.icon,
                              style: const TextStyle(fontSize: 80),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const SizedBox(
                          width: 140,
                          child: LinearProgressIndicator(
                            backgroundColor: Colors.white24,
                            valueColor:
                                AlwaysStoppedAnimation(AppColors.primary),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text('Loading 3D model...',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                ),

              // Auto-hide loading after 4 seconds
              Builder(builder: (_) {
                if (!_modelLoaded) {
                  Future.delayed(const Duration(seconds: 4), () {
                    if (mounted) setState(() => _modelLoaded = true);
                  });
                }
                return const SizedBox.shrink();
              }),
            ],
          ),
        ),

        // Part annotation labels
        if (_modelLoaded)
          ...labels.map((label) => _buildAnnotation(label, size)),

        // Machine name tag
        Positioned(
          top: size.height * 0.56,
          left: 0, right: 0,
          child: Center(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.75),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppColors.primary.withOpacity(0.6)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8, height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    scanResult.machine.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  MachineStatusBadge(status: scanResult.machine.status),
                ],
              ),
            ),
          ),
        ),

        // View Details button
        if (!_showDetails)
          Positioned(
            bottom: 36, left: 40, right: 40,
            child: GestureDetector(
              onTap: () => setState(() => _showDetails = true),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.5),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.info_outline_rounded,
                        color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text('View Details',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                  ],
                ),
              ),
            ),
          ),

        // Details panel
        if (_showDetails)
          Positioned(
            bottom: 0, left: 0, right: 0,
            height: size.height * 0.52,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.background.withOpacity(0.97),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(
                  top: BorderSide(
                      color: AppColors.primary.withOpacity(0.4),
                      width: 1.5),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Text(
                          '${scanResult.machine.type.icon}  ${scanResult.machine.name}',
                          style: AppTextStyles.titleMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 15),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _showDetails = false),
                          child: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColors.textSecondary),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _resetScan,
                          child: const Icon(
                              Icons.qr_code_scanner_rounded,
                              color: AppColors.primary,
                              size: 22),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1),
                  Expanded(
                    child: Padding(
                      padding:
                          const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: ArOverlayPanel(scanResult: scanResult),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAnnotation(_PartLabel label, Size size) {
    final x = label.position.dx * size.width;
    final y = 80 + label.position.dy * (size.height * 0.52);
    final isLeft = label.position.dx < 0.5;

    return Positioned(
      left: isLeft ? 4 : null,
      right: isLeft ? null : (size.width - x).clamp(4.0, size.width * 0.5),
      top: y - 12,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment:
            isLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
        children: isLeft
            ? [
                Container(
                  padding: const EdgeInsets.only(left: 8, right: 10, top: 5, bottom: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.78),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.primary.withOpacity(0.7)),
                  ),
                  child: Text(label.name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ),
                CustomPaint(
                  size: const Size(30, 2),
                  painter: _ArrowPainter(),
                ),
                Container(
                  width: 6, height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary,
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.primary.withOpacity(0.6),
                          blurRadius: 6,
                          spreadRadius: 1),
                    ],
                  ),
                ),
              ]
            : [
                Container(
                  width: 6, height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary,
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.primary.withOpacity(0.6),
                          blurRadius: 6,
                          spreadRadius: 1),
                    ],
                  ),
                ),
                CustomPaint(
                  size: const Size(30, 2),
                  painter: _ArrowPainter(),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.78),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.primary.withOpacity(0.7)),
                  ),
                  child: Text(label.name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ),
              ],
      ),
    );
  }

  Widget _buildViewfinder(Size size) {
    final boxSize = size.width * 0.68;
    final boxLeft = (size.width - boxSize) / 2;
    final boxTop = size.height * 0.28;

    return Stack(
      children: [
        CustomPaint(
          size: size,
          painter: _ViewfinderPainter(
              boxSize: boxSize, boxLeft: boxLeft, boxTop: boxTop),
        ),
        Positioned(
          left: boxLeft, top: boxTop,
          width: boxSize, height: boxSize,
          child: AnimatedBuilder(
            animation: _scanLineAnim,
            builder: (_, __) => Stack(children: [
              Positioned(
                top: boxSize * _scanLineAnim.value,
                left: 0, right: 0,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.transparent,
                      AppColors.primary.withOpacity(0.8),
                      AppColors.primary,
                      AppColors.primary.withOpacity(0.8),
                      Colors.transparent,
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
        Positioned(
          bottom: size.height * 0.14,
          left: 0, right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Point camera at machine QR code',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(bool hasMachine) {
    return SafeArea(
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            _iconBtn(
                Icons.arrow_back_ios_new_rounded, () => context.pop()),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.primary.withOpacity(0.5)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.view_in_ar_rounded,
                        color: AppColors.primary, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      hasMachine ? 'AR ACTIVE' : 'AR INSPECTION',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                        fontSize: 12,
                      ),
                    ),
                    if (hasMachine) ...[
                      const SizedBox(width: 6),
                      PulsingDot(color: AppColors.primary, size: 6),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            _iconBtn(
              _torchOn
                  ? Icons.flash_on_rounded
                  : Icons.flash_off_rounded,
              () {
                _scanCtrl.toggleTorch();
                setState(() => _torchOn = !_torchOn);
              },
              color: _torchOn ? Colors.yellow : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap, {Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: color ?? Colors.white, size: 20),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      Paint()
        ..color = const Color(0xFF00D4FF)
        ..strokeWidth = 1.5,
    );
  }
  @override
  bool shouldRepaint(_) => false;
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00D4FF).withOpacity(0.10)
      ..strokeWidth = 0.8;
    const spacing = 40.0;
    final startY = size.height * 0.58;
    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, startY), Offset(x, size.height), paint);
    }
    for (double y = startY; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }
  @override
  bool shouldRepaint(_) => false;
}

class _ViewfinderPainter extends CustomPainter {
  final double boxSize, boxLeft, boxTop;
  _ViewfinderPainter(
      {required this.boxSize,
      required this.boxLeft,
      required this.boxTop});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()
          ..addRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(boxLeft, boxTop, boxSize, boxSize),
            const Radius.circular(12),
          )),
      ),
      Paint()..color = Colors.black.withOpacity(0.55),
    );
    final p = Paint()
      ..color = const Color(0xFF00D4FF)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 28.0;
    final l = boxLeft; final t = boxTop;
    final r = boxLeft + boxSize; final b = boxTop + boxSize;
    canvas.drawLine(Offset(l, t), Offset(l + len, t), p);
    canvas.drawLine(Offset(l, t), Offset(l, t + len), p);
    canvas.drawLine(Offset(r, t), Offset(r - len, t), p);
    canvas.drawLine(Offset(r, t), Offset(r, t + len), p);
    canvas.drawLine(Offset(l, b), Offset(l + len, b), p);
    canvas.drawLine(Offset(l, b), Offset(l, b - len), p);
    canvas.drawLine(Offset(r, b), Offset(r - len, b), p);
    canvas.drawLine(Offset(r, b), Offset(r, b - len), p);
  }
  @override
  bool shouldRepaint(_) => false;
}