import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../domain/entities/defect_entity.dart';
import '../providers/defect_provider.dart';

class DefectDetectionScreen extends ConsumerWidget {
  final String? machineId;
  const DefectDetectionScreen({super.key, this.machineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(defectDetectionProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainer,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('DEFECT DETECTION',
                style: AppTextStyles.titleLarge.copyWith(letterSpacing: 2)),
            Text('YOLOv8 COMPUTER VISION',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.critical, letterSpacing: 1.5)),
          ],
        ),
        actions: [
          if (state.capturedImage != null || state.result != null)
            TextButton(
              onPressed: () =>
                  ref.read(defectDetectionProvider.notifier).reset(),
              child: Text('RESET',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textSecondary, letterSpacing: 1)),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant),
        ),
      ),
      body: state.result != null
          ? _ResultView(report: state.result!, machineId: machineId)
          : state.capturedImage != null
              ? _PreviewView(
                  image: state.capturedImage!,
                  machineId: machineId ?? '',
                  isAnalysing: state.isAnalysing,
                  error: state.error,
                )
              : _CaptureView(machineId: machineId),
    );
  }
}

// ── Capture view ──────────────────────────────────────────────────────
class _CaptureView extends StatelessWidget {
  final String? machineId;
  const _CaptureView({this.machineId});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Scanner frame decoration
              Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.critical.withOpacity(0.3)),
                  color: AppColors.surfaceVariant,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      painter: _CornerPainter(color: AppColors.critical),
                      size: const Size(240, 240),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.camera_enhance_outlined,
                            size: 56, color: AppColors.critical.withOpacity(0.6)),
                        const SizedBox(height: 12),
                        Text('Point at machine\ncomponent',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              Text('DETECT DEFECTS USING AI',
                  style: AppTextStyles.headlineMedium
                      .copyWith(letterSpacing: 1.5, textBaseline: TextBaseline.alphabetic)),
              const SizedBox(height: 8),
              Text(
                'YOLOv8 detects cracks, corrosion, leakage,\nbearing wear, misalignment and belt damage.',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Camera button
              _CaptureButton(machineId: machineId),
            ],
          ),
        ),
      );
}

class _CaptureButton extends ConsumerWidget {
  final String? machineId;
  const _CaptureButton({this.machineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
        children: [
          CyberButton(
            label: 'Take Photo',
            color: AppColors.critical,
            icon: Icons.camera_alt_rounded,
            onTap: () => _pickImage(ref, ImageSource.camera),
          ),
          const SizedBox(height: 12),
          CyberButton(
            label: 'Choose from Gallery',
            outlined: true,
            color: AppColors.critical,
            icon: Icons.photo_library_outlined,
            onTap: () => _pickImage(ref, ImageSource.gallery),
          ),
        ],
      );

  Future<void> _pickImage(WidgetRef ref, ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1280,
      maxHeight: 1280,
    );
    if (picked != null) {
      ref.read(defectDetectionProvider.notifier).setImage(File(picked.path));
    }
  }
}

// ── Preview view ──────────────────────────────────────────────────────
class _PreviewView extends ConsumerWidget {
  final File image;
  final String machineId;
  final bool isAnalysing;
  final String? error;
  const _PreviewView({
    required this.image,
    required this.machineId,
    required this.isAnalysing,
    this.error,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(image, fit: BoxFit.cover),
                if (isAnalysing)
                  Container(
                    color: Colors.black54,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: AppColors.critical),
                          SizedBox(height: 20),
                          Text('Analysing with YOLOv8…',
                              style: TextStyle(color: Colors.white, fontSize: 16)),
                          SizedBox(height: 8),
                          Text('Detecting defects…',
                              style: TextStyle(color: Colors.white54, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                // Corner brackets
                Positioned.fill(
                  child: CustomPaint(
                    painter: _CornerPainter(color: AppColors.critical),
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.all(20),
            color: AppColors.surface,
            child: Column(
              children: [
                if (error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.critical.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.critical.withOpacity(0.4)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppColors.critical, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(error!,
                              style: AppTextStyles.bodySmall
                                  .copyWith(color: AppColors.critical))),
                    ]),
                  ),
                CyberButton(
                  label: isAnalysing ? 'Analysing…' : 'Analyse for Defects',
                  color: AppColors.critical,
                  icon: Icons.document_scanner_rounded,
                  loading: isAnalysing,
                  onTap: isAnalysing
                      ? null
                      : () => ref
                          .read(defectDetectionProvider.notifier)
                          .analyse(machineId),
                ),
                const SizedBox(height: 12),
                CyberButton(
                  label: 'Retake Photo',
                  outlined: true,
                  color: AppColors.critical,
                  icon: Icons.refresh_rounded,
                  onTap: () =>
                      ref.read(defectDetectionProvider.notifier).reset(),
                ),
              ],
            ),
          ),
        ],
      );
}

// ── Result view ───────────────────────────────────────────────────────
class _ResultView extends StatelessWidget {
  final DefectReport report;
  final String? machineId;
  const _ResultView({required this.report, this.machineId});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: Column(
          children: [
            // Annotated image
            Stack(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 280,
                  child: report.annotatedImageUrl.isNotEmpty
                      ? Image.network(
                          report.annotatedImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: AppColors.surfaceVariant,
                            child: const Center(
                                child: Icon(Icons.image_not_supported_outlined,
                                    size: 48, color: AppColors.textHint)),
                          ),
                        )
                      : Container(
                          color: AppColors.surfaceVariant,
                          child: const Center(
                              child: Icon(Icons.image_outlined,
                                  size: 48, color: AppColors.textHint)),
                        ),
                ),
                // Result banner
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black87, Colors.transparent],
                      ),
                    ),
                    child: Row(children: [
                      Icon(
                        report.hasCritical
                            ? Icons.error_rounded
                            : report.hasDefects
                                ? Icons.warning_rounded
                                : Icons.check_circle_rounded,
                        color: report.hasCritical
                            ? AppColors.critical
                            : report.hasDefects
                                ? AppColors.warning
                                : AppColors.secondary,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        report.hasCritical
                            ? 'Critical Defects Found!'
                            : report.hasDefects
                                ? '${report.defects.length} Defect(s) Detected'
                                : 'No Defects Found — Machine OK',
                        style: AppTextStyles.titleLarge
                            .copyWith(color: Colors.white),
                      ),
                    ]),
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary stats
                  Row(children: [
                    Expanded(
                        child: _SummaryChip(
                            label: 'Defects',
                            value: '${report.defects.length}',
                            color: report.hasDefects
                                ? AppColors.critical
                                : AppColors.secondary)),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _SummaryChip(
                            label: 'Critical',
                            value: '${report.defects.where((d) => d.severity == DefectSeverity.critical).length}',
                            color: AppColors.critical)),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _SummaryChip(
                            label: 'Timestamp',
                            value: '${report.timestamp.hour.toString().padLeft(2, '0')}:${report.timestamp.minute.toString().padLeft(2, '0')}',
                            color: AppColors.primary)),
                  ]),

                  const SizedBox(height: 20),

                  if (report.defects.isEmpty)
                    GlassCard(
                      borderColor: AppColors.secondary.withOpacity(0.3),
                      padding: const EdgeInsets.all(20),
                      child: Column(children: [
                        const Icon(Icons.check_circle_outline,
                            size: 48, color: AppColors.secondary),
                        const SizedBox(height: 12),
                        Text('Machine is in good visual condition.',
                            style: AppTextStyles.headlineMedium,
                            textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Text('No cracks, corrosion, leakage, or mechanical defects were detected.',
                            style: AppTextStyles.bodyMedium,
                            textAlign: TextAlign.center),
                      ]),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text('DETECTED DEFECTS',
                              style: AppTextStyles.bodySmall
                                  .copyWith(letterSpacing: 2, color: AppColors.textSecondary)),
                          const SizedBox(width: 10),
                          const Expanded(child: NeonDivider(color: AppColors.critical)),
                        ]),
                        const SizedBox(height: 12),
                        ...report.defects.map((d) => _DefectCard(defect: d)),
                      ],
                    ),

                  const SizedBox(height: 20),

                  // Actions
                  Consumer(
                    builder: (ctx, ref, _) => CyberButton(
                      label: 'Scan Another',
                      icon: Icons.camera_alt_rounded,
                      color: AppColors.critical,
                      onTap: () => ref.read(defectDetectionProvider.notifier).reset(),
                    ),
                  ),

                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      );
}

class _DefectCard extends StatelessWidget {
  final DetectedDefect defect;
  const _DefectCard({required this.defect});

  Color get _sevColor => switch (defect.severity) {
        DefectSeverity.critical => AppColors.critical,
        DefectSeverity.high     => AppColors.critical,
        DefectSeverity.medium   => AppColors.warning,
        DefectSeverity.low      => AppColors.secondary,
      };

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _sevColor.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _sevColor.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.bug_report_outlined, color: _sevColor, size: 18),
              const SizedBox(width: 8),
              Text(defect.type.label,
                  style: AppTextStyles.titleMedium.copyWith(color: _sevColor)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _sevColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _sevColor.withOpacity(0.4)),
                ),
                child: Text(
                  defect.severity.name.toUpperCase(),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: _sevColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            // Confidence bar
            Row(children: [
              Text('Confidence: ',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textSecondary)),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: defect.confidence,
                    backgroundColor: AppColors.outlineVariant,
                    color: _sevColor,
                    minHeight: 4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text('${(defect.confidence * 100).toStringAsFixed(0)}%',
                  style: AppTextStyles.bodySmall.copyWith(color: _sevColor)),
            ]),
            const SizedBox(height: 10),
            Text('ACTION REQUIRED',
                style: AppTextStyles.bodySmall.copyWith(
                    letterSpacing: 1, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(defect.suggestedAction,
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textPrimary, height: 1.5)),
          ],
        ),
      );
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _SummaryChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(children: [
          Text(value,
              style: AppTextStyles.headlineMedium
                  .copyWith(color: color, fontSize: 22)),
          const SizedBox(height: 2),
          Text(label,
              style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
        ]),
      );
}

class _CornerPainter extends CustomPainter {
  final Color color;
  const _CornerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const len = 28.0;
    const sw  = 3.0;
    final p = Paint()
      ..color       = color
      ..strokeWidth = sw
      ..style       = PaintingStyle.stroke
      ..strokeCap   = StrokeCap.round;
    canvas.drawLine(const Offset(0, len), const Offset(0, 0), p);
    canvas.drawLine(const Offset(0, 0), const Offset(len, 0), p);
    canvas.drawLine(Offset(size.width - len, 0), Offset(size.width, 0), p);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, len), p);
    canvas.drawLine(Offset(0, size.height - len), Offset(0, size.height), p);
    canvas.drawLine(Offset(0, size.height), Offset(len, size.height), p);
    canvas.drawLine(
        Offset(size.width - len, size.height), Offset(size.width, size.height), p);
    canvas.drawLine(
        Offset(size.width, size.height - len), Offset(size.width, size.height), p);
  }

  @override
  bool shouldRepaint(_) => false;
}
