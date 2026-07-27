import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../machines/presentation/providers/machine_provider.dart';
import '../providers/prediction_provider.dart';
import '../widgets/prediction_widgets.dart';
import '../../domain/entities/prediction_result.dart';

class PredictionScreen extends ConsumerStatefulWidget {
  final String machineId;
  const PredictionScreen({super.key, required this.machineId});

  @override
  ConsumerState<PredictionScreen> createState() => _PredictionScreenState();
}

class _PredictionScreenState extends ConsumerState<PredictionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    // Load latest on open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(predictionNotifierProvider(widget.machineId).notifier)
          .loadLatest(widget.machineId);
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final machine     = ref.watch(machineByIdProvider(widget.machineId)).valueOrNull;
    final predAsync   = ref.watch(predictionNotifierProvider(widget.machineId));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (ctx, _) => [
          SliverAppBar(
            pinned: true,
            backgroundColor: AppColors.surfaceContainer,
            leading: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(machine?.name ?? 'AI Prediction',
                    style: AppTextStyles.titleLarge),
                Text('XGBOOST FAILURE PREDICTION',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.secondary, letterSpacing: 1.5)),
              ],
            ),
            actions: [
              // Re-run button
              predAsync.isLoading
                  ? const Padding(
                      padding: EdgeInsets.only(right: 16),
                      child: SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.primary),
                      ))
                  : IconButton(
                      onPressed: () => ref
                          .read(predictionNotifierProvider(widget.machineId).notifier)
                          .runPrediction(widget.machineId),
                      icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
                      tooltip: 'Run Prediction',
                    ),
            ],
            bottom: TabBar(
              controller: _tabCtrl,
              indicatorColor: AppColors.secondary,
              labelColor: AppColors.secondary,
              unselectedLabelColor: AppColors.textSecondary,
              dividerColor: AppColors.outlineVariant,
              labelStyle: AppTextStyles.bodySmall
                  .copyWith(fontWeight: FontWeight.w700, letterSpacing: 1),
              tabs: const [Tab(text: 'HEALTH'), Tab(text: 'TREND'), Tab(text: 'ACTIONS')],
            ),
          ),
        ],
        body: predAsync.when(
          loading: () => const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.secondary),
                  SizedBox(height: 16),
                  Text('Running XGBoost model…',
                      style: TextStyle(color: AppColors.textSecondary)),
                ],
              )),
          error: (e, _) => _ErrorState(
              message: e.toString(),
              onRetry: () => ref
                  .read(predictionNotifierProvider(widget.machineId).notifier)
                  .runPrediction(widget.machineId)),
          data: (result) {
            if (result == null) {
              return _NoPredictionState(
                onRun: () => ref
                    .read(predictionNotifierProvider(widget.machineId).notifier)
                    .runPrediction(widget.machineId),
              );
            }
            return TabBarView(
              controller: _tabCtrl,
              children: [
                _HealthTab(result: result, machineId: widget.machineId),
                _TrendTab(result: result),
                _ActionsTab(machineId: widget.machineId),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: predAsync.isLoading
            ? null
            : () => ref
                .read(predictionNotifierProvider(widget.machineId).notifier)
                .runPrediction(widget.machineId),
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.background,
        icon: const Icon(Icons.psychology_rounded),
        label: Text('RUN PREDICTION',
            style: AppTextStyles.labelLarge
                .copyWith(color: AppColors.background, fontSize: 12)),
      ),
    );
  }
}

// ── Health tab ────────────────────────────────────────────────────────
class _HealthTab extends StatelessWidget {
  final PredictionResult result;
  final String machineId;
  const _HealthTab({required this.result, required this.machineId});

  Color get _statusColor => switch (result.status) {
        HealthStatus.healthy  => AppColors.secondary,
        HealthStatus.warning  => AppColors.warning,
        HealthStatus.critical => AppColors.critical,
      };

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Big gauge
            Center(
              child: HealthScoreGauge(
                score: result.healthScore,
                status: result.status,
                size: 220,
              ),
            ),

            const SizedBox(height: 24),

            // Metric cards row
            Row(
              children: [
                Expanded(child: _MetricCard(
                  label: 'FAILURE PROB.',
                  value: '${(result.failureProbability * 100).toStringAsFixed(1)}%',
                  icon: Icons.warning_amber_rounded,
                  color: result.failureProbability > 0.6
                      ? AppColors.critical
                      : result.failureProbability > 0.3
                          ? AppColors.warning
                          : AppColors.secondary,
                )),
                const SizedBox(width: 10),
                Expanded(child: _MetricCard(
                  label: 'RUL',
                  value: '${result.rul.toStringAsFixed(0)} days',
                  icon: Icons.hourglass_bottom_rounded,
                  color: result.rul < 7
                      ? AppColors.critical
                      : result.rul < 30
                          ? AppColors.warning
                          : AppColors.secondary,
                )),
              ],
            ),

            const SizedBox(height: 10),

            // Estimated failure date
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _statusColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _statusColor.withOpacity(0.3)),
              ),
              child: Row(children: [
                Icon(Icons.event_rounded, color: _statusColor, size: 20),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ESTIMATED FAILURE DATE',
                        style: AppTextStyles.bodySmall
                            .copyWith(letterSpacing: 1.5, color: AppColors.textSecondary)),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(result.estimatedFailureDate),
                      style: AppTextStyles.headlineMedium.copyWith(color: _statusColor),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  '${result.rul.toStringAsFixed(0)}d',
                  style: AppTextStyles.displayMedium.copyWith(color: _statusColor),
                ),
              ]),
            ),

            const SizedBox(height: 20),

            // Feature importance
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.insights_rounded, size: 16, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('FEATURE IMPORTANCE',
                        style: AppTextStyles.bodySmall
                            .copyWith(letterSpacing: 1.5, color: AppColors.primary)),
                  ]),
                  const SizedBox(height: 14),
                  FeatureImportanceChart(importance: result.featureImportance),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Timestamp
            Text(
              'Last prediction: ${_formatDateTime(result.timestamp)}',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textHint),
            ),

            const SizedBox(height: 80),
          ],
        ),
      );

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';

  String _formatDateTime(DateTime d) =>
      '${_formatDate(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
}

// ── Trend tab ─────────────────────────────────────────────────────────
class _TrendTab extends ConsumerWidget {
  final PredictionResult result;
  const _TrendTab({required this.result});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionLabel('HEALTH SCORE TREND (30 DAYS)'),
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: HealthTrendChart(trend: result.trend, status: result.status),
            ),
            const SizedBox(height: 20),
            _SectionLabel('PREDICTION HISTORY'),
            const SizedBox(height: 12),
            // History from provider
            Consumer(builder: (ctx, ref2, _) {
              final histAsync = ref2.watch(
                  predictionHistoryProvider(result.machineId));
              return histAsync.when(
                loading: () => const Center(
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.secondary)),
                error: (_, __) => const SizedBox.shrink(),
                data: (history) {
                  if (history.isEmpty) {
                    return Text('No history yet.',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.textHint));
                  }
                  return Column(
                    children: history.take(10).map((r) => _HistoryRow(result: r)).toList(),
                  );
                },
              );
            }),
            const SizedBox(height: 80),
          ],
        ),
      );
}

class _HistoryRow extends StatelessWidget {
  final PredictionResult result;
  const _HistoryRow({required this.result});

  @override
  Widget build(BuildContext context) {
    final color = switch (result.status) {
      HealthStatus.healthy  => AppColors.secondary,
      HealthStatus.warning  => AppColors.warning,
      HealthStatus.critical => AppColors.critical,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 10),
        Text(
          '${result.timestamp.day}/${result.timestamp.month}/'
          '${result.timestamp.year}',
          style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
        ),
        const Spacer(),
        Text('Score: ',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
        Text('${result.healthScore.toStringAsFixed(0)}',
            style: AppTextStyles.titleMedium.copyWith(color: color)),
        const SizedBox(width: 12),
        Text('RUL: ',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
        Text('${result.rul.toStringAsFixed(0)}d',
            style: AppTextStyles.titleMedium.copyWith(color: AppColors.textPrimary)),
      ]),
    );
  }
}

// ── Actions tab ───────────────────────────────────────────────────────
class _ActionsTab extends ConsumerWidget {
  final String machineId;
  const _ActionsTab({required this.machineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recsAsync = ref.watch(recommendationsProvider(machineId));
    return recsAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.secondary)),
      error: (e, _) => Center(child: Text('$e')),
      data: (recs) {
        if (recs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline, size: 56, color: AppColors.secondary),
                SizedBox(height: 16),
                Text('No immediate actions needed!',
                    style: TextStyle(color: AppColors.textSecondary)),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ...recs.map((r) => _RecommendationCard(rec: r)),
            const SizedBox(height: 80),
          ],
        );
      },
    );
  }
}

class _RecommendationCard extends StatefulWidget {
  final MaintenanceRecommendation rec;
  const _RecommendationCard({required this.rec});

  @override
  State<_RecommendationCard> createState() => _RecommendationCardState();
}

class _RecommendationCardState extends State<_RecommendationCard> {
  bool _expanded = false;

  Color get _priorityColor => switch (widget.rec.priority) {
        'HIGH'   => AppColors.critical,
        'MEDIUM' => AppColors.warning,
        _        => AppColors.secondary,
      };

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => setState(() => _expanded = !_expanded),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _expanded
                  ? _priorityColor.withOpacity(0.5)
                  : AppColors.outlineVariant,
            ),
            boxShadow: _expanded
                ? [BoxShadow(color: _priorityColor.withOpacity(0.12), blurRadius: 12)]
                : null,
          ),
          child: Column(
            children: [
              // Header
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: _priorityColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _priorityColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _priorityColor.withOpacity(0.4)),
                        ),
                        child: Text(widget.rec.priority,
                            style: AppTextStyles.bodySmall.copyWith(
                                color: _priorityColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
                                letterSpacing: 0.5)),
                      ),
                      const SizedBox(width: 10),
                      Text(widget.rec.component,
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.textSecondary)),
                      const Spacer(),
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Text(widget.rec.issue,
                        style: AppTextStyles.titleLarge.copyWith(fontSize: 15)),
                    const SizedBox(height: 6),
                    Row(children: [
                      Icon(Icons.schedule_rounded, size: 13, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text('Within ${widget.rec.estimatedDays} days',
                          style: AppTextStyles.bodySmall.copyWith(fontSize: 11)),
                      const SizedBox(width: 16),
                      Icon(Icons.timer_outlined, size: 13, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(widget.rec.estimatedDuration,
                          style: AppTextStyles.bodySmall.copyWith(fontSize: 11)),
                    ]),

                    // Expanded content
                    if (_expanded) ...[
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.outlineVariant),
                      const SizedBox(height: 10),
                      Text('ACTION CHECKLIST',
                          style: AppTextStyles.bodySmall
                              .copyWith(letterSpacing: 1.5, color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      ...widget.rec.actions.asMap().entries.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 20, height: 20,
                              margin: const EdgeInsets.only(right: 10, top: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: _priorityColor.withOpacity(0.5)),
                              ),
                              child: Center(
                                child: Text('${e.key + 1}',
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: _priorityColor,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ),
                            Expanded(
                              child: Text(e.value,
                                  style: AppTextStyles.bodyMedium
                                      .copyWith(color: AppColors.textPrimary)),
                            ),
                          ],
                        ),
                      )),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

// ── Helpers ───────────────────────────────────────────────────────────
class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _MetricCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(label,
                  style: AppTextStyles.bodySmall
                      .copyWith(fontSize: 10, letterSpacing: 1, color: color)),
            ]),
            const SizedBox(height: 8),
            Text(value,
                style: AppTextStyles.headlineMedium.copyWith(color: color, fontSize: 20)),
          ],
        ),
      );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(text,
              style: AppTextStyles.bodySmall
                  .copyWith(letterSpacing: 2, color: AppColors.textSecondary)),
          const SizedBox(width: 10),
          const Expanded(child: NeonDivider()),
        ],
      );
}

class _NoPredictionState extends StatelessWidget {
  final VoidCallback onRun;
  const _NoPredictionState({required this.onRun});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.secondary.withOpacity(0.1),
                  border: Border.all(color: AppColors.secondary.withOpacity(0.4)),
                ),
                child: const Icon(Icons.psychology_rounded,
                    size: 40, color: AppColors.secondary),
              ),
              const SizedBox(height: 20),
              Text('No Prediction Yet',
                  style: AppTextStyles.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Tap "Run Prediction" to analyse current sensor data with the XGBoost model.',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              CyberButton(
                label: 'Run Prediction Now',
                color: AppColors.secondary,
                icon: Icons.psychology_rounded,
                onTap: onRun,
              ),
            ],
          ),
        ),
      );
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 48, color: AppColors.critical),
              const SizedBox(height: 16),
              Text('Prediction Failed', style: AppTextStyles.headlineMedium),
              const SizedBox(height: 8),
              Text(message,
                  style: AppTextStyles.bodySmall,
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),
              CyberButton(label: 'Retry', color: AppColors.critical, onTap: onRetry),
            ],
          ),
        ),
      );
}
