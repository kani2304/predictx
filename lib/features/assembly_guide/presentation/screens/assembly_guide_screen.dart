import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/api_key_service.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../domain/entities/assembly_guide.dart';
import '../providers/assembly_guide_provider.dart';

class AssemblyGuideScreen extends ConsumerWidget {
  const AssemblyGuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(assemblyGuideProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary, size: 20),
        ),
        title: Text('ASSEMBLY GUIDE',
            style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.textPrimary,
                letterSpacing: 2,
                fontWeight: FontWeight.w700)),
        centerTitle: true,
        actions: [
          if (state.status == AssemblyStatus.done)
            IconButton(
              onPressed: () => ref.read(assemblyGuideProvider.notifier).reset(),
              icon: const Icon(Icons.refresh_rounded,
                  color: AppColors.primary),
              tooltip: 'Scan new machine',
            ),
          // Language toggle
          if (state.status == AssemblyStatus.done)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _LanguageToggle(),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.cardBorder),
        ),
      ),
      body: switch (state.status) {
        AssemblyStatus.idle     => _IdleScreen(),
        AssemblyStatus.capturing => _LoadingScreen(message: 'Opening camera...'),
        AssemblyStatus.analyzing => _AnalyzingScreen(image: state.capturedImage),
        AssemblyStatus.done     => _GuideScreen(guide: state.guide!, image: state.capturedImage),
        AssemblyStatus.error    => _ErrorScreen(error: state.error ?? 'Unknown error'),
      },
    );
  }
}

// ── Language toggle ───────────────────────────────────────────────────
class _LanguageToggle extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(assemblyLanguageProvider);
    return GestureDetector(
      onTap: () => ref.read(assemblyLanguageProvider.notifier).state =
          lang == 'en' ? 'hi' : 'en',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withOpacity(0.4)),
        ),
        child: Text(
          lang == 'en' ? '🇬🇧 EN' : '🇮🇳 HI',
          style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.primary, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

// ── Idle screen ───────────────────────────────────────────────────────
class _IdleScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apiKey = ref.watch(apiKeyProvider);
    final hasKey = apiKey != null && apiKey.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),

          // Hero illustration
          Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  AppColors.primary.withOpacity(0.15),
                  AppColors.background,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🤖', style: TextStyle(fontSize: 60)),
                const SizedBox(height: 12),
                Text('AI Assembly Guide',
                    style: AppTextStyles.headlineMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800)),
                Text('मशीन असेंबली गाइड',
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Description
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  Text('How it works / कैसे काम करता है',
                      style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 12),
                _HowItWorksRow('1', '📸',
                    'Take a photo of any machine',
                    'किसी भी मशीन की फोटो लें'),
                _HowItWorksRow('2', '🤖',
                    'AI identifies the machine',
                    'AI मशीन को पहचानता है'),
                _HowItWorksRow('3', '📋',
                    'Get step-by-step assembly guide',
                    'चरण-दर-चरण असेंबली गाइड पाएं'),
                _HowItWorksRow('4', '⚠️',
                    'Learn common mistakes to avoid',
                    'सामान्य गलतियां जानें जो टालनी हैं'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Supported machines
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Supported Machines / समर्थित मशीनें',
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 1)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    '🖨️ 3D Printer', '⚙️ Motor', '🔄 Pump',
                    '🔩 CNC Machine', '⚡ Generator', '🔧 Gearbox',
                    '🌀 Compressor', '🏗️ Conveyor', '🔬 Any Machine',
                  ].map((m) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(m,
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary, fontSize: 12)),
                  )).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // API key warning
          if (!hasKey)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warning.withOpacity(0.4)),
              ),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded,
                    color: AppColors.warning, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Add Anthropic API key in Settings for AI analysis. Without it, a demo guide will be shown.',
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.warning, fontSize: 12, height: 1.4),
                  ),
                ),
              ]),
            ),
          const SizedBox(height: 24),

          // Camera button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () =>
                  ref.read(assemblyGuideProvider.notifier).captureFromCamera(),
              icon: const Icon(Icons.camera_alt_rounded, size: 24),
              label: const Text('TAKE PHOTO OF MACHINE\nमशीन की फोटो लें',
                  textAlign: TextAlign.center),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                textStyle: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800, fontSize: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Gallery button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () =>
                  ref.read(assemblyGuideProvider.notifier).pickFromGallery(),
              icon: const Icon(Icons.photo_library_rounded),
              label: const Text('PICK FROM GALLERY / गैलरी से चुनें'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _HowItWorksRow extends StatelessWidget {
  final String num, icon, en, hi;
  const _HowItWorksRow(this.num, this.icon, this.en, this.hi);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Container(
            width: 24, height: 24,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(num,
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 11)),
            ),
          ),
          const SizedBox(width: 10),
          Text(icon, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(en, style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary, fontSize: 12)),
                Text(hi, style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary, fontSize: 11)),
              ],
            ),
          ),
        ]),
      );
}

// ── Loading screen ────────────────────────────────────────────────────
class _LoadingScreen extends StatelessWidget {
  final String message;
  const _LoadingScreen({required this.message});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation(AppColors.primary)),
          const SizedBox(height: 16),
          Text(message, style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.textPrimary)),
        ]),
      );
}

// ── Analyzing screen ──────────────────────────────────────────────────
class _AnalyzingScreen extends StatefulWidget {
  final XFile? image;
  const _AnalyzingScreen({this.image});

  @override
  State<_AnalyzingScreen> createState() => _AnalyzingScreenState();
}

class _AnalyzingScreenState extends State<_AnalyzingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late AnimationController _scanCtrl;
  late Animation<double> _pulse;
  late Animation<double> _scan;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _scanCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
    _pulse = Tween<double>(begin: 0.8, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _scan = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _scanCtrl, curve: Curves.linear));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _scanCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Image with scan animation
            if (widget.image != null)
              Stack(
                alignment: Alignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: FutureBuilder<Uint8List>(
                      future: widget.image!.readAsBytes(),
                      builder: (context, snap) {
                        if (!snap.hasData) return const SizedBox(height: 250);
                        return Image.memory(snap.data!,
                            height: 250, fit: BoxFit.cover);
                      },
                    ),
                  ),
                  // Scan line
                  AnimatedBuilder(
                    animation: _scan,
                    builder: (_, __) => Positioned(
                      top: 250 * _scan.value,
                      left: 0, right: 0,
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Colors.transparent,
                            AppColors.primary,
                            Colors.transparent,
                          ]),
                          boxShadow: [
                            BoxShadow(
                                color: AppColors.primary.withOpacity(0.8),
                                blurRadius: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Border overlay
                  Container(
                    height: 250,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.primary.withOpacity(0.6), width: 2),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 32),

            // Pulsing icon
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Transform.scale(
                scale: _pulse.value,
                child: Container(
                  width: 70, height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withOpacity(0.15),
                    border: Border.all(
                        color: AppColors.primary.withOpacity(0.5), width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 5),
                    ],
                  ),
                  child: const Center(
                      child: Text('🤖', style: TextStyle(fontSize: 32))),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Text('AI Analyzing Machine...',
                style: AppTextStyles.headlineMedium.copyWith(
                    color: AppColors.primary, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('मशीन को पहचाना जा रहा है...',
                style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            Text(
              'Identifying machine type, components,\nand generating assembly guide',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textHint, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error screen ──────────────────────────────────────────────────────
class _ErrorScreen extends ConsumerWidget {
  final String error;
  const _ErrorScreen({required this.error});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.error_outline_rounded,
                color: AppColors.critical, size: 64),
            const SizedBox(height: 16),
            Text('Analysis Failed',
                style: AppTextStyles.headlineMedium.copyWith(
                    color: AppColors.critical)),
            const SizedBox(height: 12),
            Text(error,
                style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary, height: 1.5),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            CyberButton(
              label: 'Try Again',
              icon: Icons.refresh_rounded,
              onTap: () => ref.read(assemblyGuideProvider.notifier).reset(),
            ),
          ]),
        ),
      );
}

// ── Guide screen ──────────────────────────────────────────────────────
class _GuideScreen extends ConsumerStatefulWidget {
  final AssemblyGuide guide;
  final XFile? image;
  const _GuideScreen({required this.guide, this.image});

  @override
  ConsumerState<_GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends ConsumerState<_GuideScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang     = ref.watch(assemblyLanguageProvider);
    final guide    = widget.guide;
    final isHi     = lang == 'hi';
    final name     = isHi ? guide.machineNameHi : guide.machineNameEn;
    final desc     = isHi ? guide.descriptionHi : guide.descriptionEn;

    return Column(
      children: [
        // Machine header
        Container(
          padding: const EdgeInsets.all(16),
          color: AppColors.surface,
          child: Row(children: [
            // Machine image thumbnail
            if (widget.image != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FutureBuilder<Uint8List>(
                  future: widget.image!.readAsBytes(),
                  builder: (context, snap) {
                    if (!snap.hasData) return const SizedBox(width: 70, height: 70);
                    return Image.memory(snap.data!,
                        width: 70, height: 70, fit: BoxFit.cover);
                  },
                ),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16)),
                  Text(desc,
                      style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          height: 1.3),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Row(children: [
                    _Badge(guide.difficulty,
                        guide.difficulty == 'Beginner'
                            ? AppColors.secondary
                            : guide.difficulty == 'Intermediate'
                                ? AppColors.warning
                                : AppColors.critical),
                    const SizedBox(width: 8),
                    _Badge('⏱ ${guide.totalTime}', AppColors.primary),
                  ]),
                ],
              ),
            ),
          ]),
        ),

        // Tab bar
        TabBar(
          controller: _tabCtrl,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          labelStyle: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w700, fontSize: 11),
          tabs: const [
            Tab(text: 'STEPS'),
            Tab(text: 'TOOLS'),
            Tab(text: 'MISTAKES'),
          ],
        ),

        // Tab views
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _StepsTab(guide: guide, isHi: isHi),
              _ToolsTab(guide: guide),
              _MistakesTab(guide: guide),
            ],
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Text(text,
            style: AppTextStyles.bodySmall.copyWith(
                color: color, fontSize: 10, fontWeight: FontWeight.w700)),
      );
}

// ── Steps tab ─────────────────────────────────────────────────────────
class _StepsTab extends ConsumerWidget {
  final AssemblyGuide guide;
  final bool isHi;
  const _StepsTab({required this.guide, required this.isHi});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentStep = ref.watch(assemblyGuideProvider).currentStep;
    final notifier    = ref.read(assemblyGuideProvider.notifier);
    final step        = guide.steps[currentStep];
    final title       = isHi ? step.titleHi : step.titleEn;
    final desc        = isHi ? step.descriptionHi : step.descriptionEn;

    return Column(
      children: [
        // Step progress bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: AppColors.surface,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Step ${currentStep + 1} of ${guide.steps.length}',
                      style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary)),
                  Text(step.estimatedTime,
                      style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (currentStep + 1) / guide.steps.length,
                  backgroundColor: AppColors.cardBorder,
                  valueColor:
                      const AlwaysStoppedAnimation(AppColors.primary),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),

        // Step content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Column(
                key: ValueKey(currentStep),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Step icon and title
                  Row(children: [
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.primary.withOpacity(0.4)),
                      ),
                      child: Center(
                        child: Text(step.icon,
                            style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(title,
                          style: AppTextStyles.headlineMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 18)),
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // Description
                  GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Text(desc,
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            height: 1.6)),
                  ),
                  const SizedBox(height: 12),

                  // Tools for this step
                  if (step.tools.isNotEmpty) ...[
                    _StepSection('🔧 Tools Required', AppColors.secondary,
                        step.tools),
                    const SizedBox(height: 10),
                  ],

                  // Warnings
                  if (step.warnings.isNotEmpty) ...[
                    _StepSection('⚠️ Warnings', AppColors.warning,
                        step.warnings),
                    const SizedBox(height: 10),
                  ],

                  // Common mistakes
                  if (step.commonMistakes.isNotEmpty) ...[
                    _StepSection('❌ Common Mistakes', AppColors.critical,
                        step.commonMistakes),
                    const SizedBox(height: 10),
                  ],

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),

        // Navigation
        Container(
          padding: const EdgeInsets.all(16),
          color: AppColors.surface,
          child: Row(children: [
            // Previous
            Expanded(
              child: OutlinedButton.icon(
                onPressed: currentStep > 0 ? notifier.prevStep : null,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('PREV'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                      color: currentStep > 0
                          ? AppColors.primary
                          : AppColors.cardBorder),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Step dots
            Row(
              children: List.generate(
                guide.steps.length,
                (i) => GestureDetector(
                  onTap: () => ref
                      .read(assemblyGuideProvider.notifier)
                      .goToStep(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: i == currentStep ? 20 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i == currentStep
                          ? AppColors.primary
                          : AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Next
            Expanded(
              child: ElevatedButton.icon(
                onPressed: currentStep < guide.steps.length - 1
                    ? notifier.nextStep
                    : null,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(currentStep < guide.steps.length - 1
                    ? 'NEXT'
                    : 'DONE ✅'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.background,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

class _StepSection extends StatelessWidget {
  final String title;
  final Color color;
  final List<String> items;
  const _StepSection(this.title, this.color, this.items);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: AppTextStyles.bodySmall.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: 0.5)),
            const SizedBox(height: 8),
            ...items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(color: color)),
                      Expanded(
                        child: Text(item,
                            style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontSize: 12,
                                height: 1.4)),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      );
}

// ── Tools tab ─────────────────────────────────────────────────────────
class _ToolsTab extends StatelessWidget {
  final AssemblyGuide guide;
  const _ToolsTab({required this.guide});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Required Tools / आवश्यक उपकरण',
              style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ...guide.requiredTools.map((tool) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(children: [
                  const Icon(Icons.build_rounded,
                      color: AppColors.secondary, size: 18),
                  const SizedBox(width: 12),
                  Text(tool,
                      style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary, fontSize: 13)),
                ]),
              )),
          const SizedBox(height: 20),
          Text('Safety Precautions / सुरक्षा सावधानियां',
              style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ...guide.safetyPrecautions.map((s) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.warning.withOpacity(0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('⚠️', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(s,
                          style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              height: 1.4)),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 20),
          // Maintenance tip
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('💡 Maintenance Tip',
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(guide.maintenanceTip,
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        height: 1.4)),
              ],
            ),
          ),
        ],
      );
}

// ── Mistakes tab ──────────────────────────────────────────────────────
class _MistakesTab extends StatelessWidget {
  final AssemblyGuide guide;
  const _MistakesTab({required this.guide});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.critical.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.critical.withOpacity(0.3)),
            ),
            child: Text(
              '❌ Common Assembly Errors\nये गलतियां मत करना — These cost time and money!',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.critical,
                  fontWeight: FontWeight.w600,
                  height: 1.5),
            ),
          ),
          const SizedBox(height: 16),
          ...guide.commonErrors.asMap().entries.map((e) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.critical.withOpacity(0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28, height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.critical.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text('${e.key + 1}',
                            style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.critical,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(e.value,
                          style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              height: 1.4)),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 40),
        ],
      );
}
