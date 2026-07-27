import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr/qr.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../machines/domain/entities/machine_entity.dart';
import '../../../machines/presentation/providers/machine_provider.dart';

class ArQrGeneratorScreen extends ConsumerWidget {
  const ArQrGeneratorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final machinesAsync = ref.watch(machinesStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: AppColors.textPrimary),
        ),
        title: Text('QR CODES',
            style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.textPrimary,
                letterSpacing: 2,
                fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Info banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppColors.primary, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Print or display these QR codes on machines. Point the AR camera at them to load live data.',
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary, fontSize: 12,
                        height: 1.4),
                  ),
                ),
              ],
            ),
          ),

          // Machine list
          Expanded(
            child: machinesAsync.when(
              loading: () => const Center(
                  child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation(AppColors.primary))),
              error: (e, _) => Center(
                  child: Text('Error: $e',
                      style: const TextStyle(color: AppColors.critical))),
              data: (machines) => machines.isEmpty
                  ? _EmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: machines.length,
                      itemBuilder: (ctx, i) =>
                          _MachineQrCard(machine: machines[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MachineQrCard extends StatefulWidget {
  final MachineEntity machine;
  const _MachineQrCard({required this.machine});

  @override
  State<_MachineQrCard> createState() => _MachineQrCardState();
}

class _MachineQrCardState extends State<_MachineQrCard> {
  bool _expanded = false;
  String get _qrData => 'predictx:machine:${widget.machine.id}';

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          // Header
          ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.12),
                border: Border.all(color: AppColors.primary.withOpacity(0.4)),
              ),
              child: Center(
                child: Text(widget.machine.type.icon,
                    style: const TextStyle(fontSize: 18)),
              ),
            ),
            title: Text(widget.machine.name,
                style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600)),
            subtitle: Text(widget.machine.type.displayName,
                style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primary, fontSize: 11)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Copy ID button
                IconButton(
                  icon: const Icon(Icons.copy_rounded,
                      size: 18, color: AppColors.textSecondary),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _qrData));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('QR data copied to clipboard'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                // Expand toggle
                IconButton(
                  icon: Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.qr_code_rounded,
                    size: 22,
                    color: AppColors.primary,
                  ),
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ),
          ),

          // Expandable QR code
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  const Divider(color: AppColors.cardBorder),
                  const SizedBox(height: 12),

                  // QR code widget
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: CustomPaint(
                      size: const Size(200, 200),
                      painter: _QrPainter(data: _qrData),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // QR data label
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(
                      _qrData,
                      style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontFamily: 'monospace'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Machine ID: ${widget.machine.id}',
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textHint, fontSize: 10),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── QR painter using qr package ───────────────────────────────────────
class _QrPainter extends CustomPainter {
  final String data;
  _QrPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    try {
      final qrCode = QrCode.fromData(
        data: data,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      );
      final qrImage = QrImage(qrCode);
      final moduleCount = qrCode.moduleCount;
      final moduleSize = size.width / moduleCount;

      final paint = Paint()..color = Colors.black;

      for (var x = 0; x < moduleCount; x++) {
        for (var y = 0; y < moduleCount; y++) {
          if (qrImage.isDark(y, x)) {
            canvas.drawRect(
              Rect.fromLTWH(
                x * moduleSize, y * moduleSize, moduleSize, moduleSize),
              paint,
            );
          }
        }
      }
    } catch (e) {
      // Fallback if QR generation fails
      final paint = Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawRect(
          Rect.fromLTWH(0, 0, size.width, size.height), paint);
      final textPainter = TextPainter(
        text: TextSpan(
          text: 'QR Error',
          style: const TextStyle(color: Colors.black, fontSize: 14),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(size.width / 2 - textPainter.width / 2,
            size.height / 2 - textPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.precision_manufacturing_outlined,
              size: 56, color: AppColors.textHint),
          const SizedBox(height: 16),
          Text('No machines yet',
              style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text('Add machines from the Machine Registry\nto generate QR codes.',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textHint, height: 1.5),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
