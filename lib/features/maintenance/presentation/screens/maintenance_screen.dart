import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../providers/maintenance_provider.dart';
import '../../domain/entities/maintenance_log.dart';

class MaintenanceScreen extends ConsumerStatefulWidget {
  final String? machineId;
  final String? machineName;
  const MaintenanceScreen({super.key, this.machineId, this.machineName});

  @override
  ConsumerState<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends ConsumerState<MaintenanceScreen>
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
    final logsAsync = ref.watch(maintenanceLogsProvider(widget.machineId));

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
            Text(widget.machineName != null
                ? 'Maintenance: ${widget.machineName}'
                : 'MAINTENANCE LOGS',
                style: AppTextStyles.titleLarge),
            Text('WORK ORDER MANAGEMENT',
                style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primaryDim, letterSpacing: 2)),
          ],
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primaryDim,
          unselectedLabelColor: AppColors.textSecondary,
          dividerColor: AppColors.outlineVariant,
          labelStyle: AppTextStyles.bodySmall
              .copyWith(fontWeight: FontWeight.w700, letterSpacing: 1),
          tabs: const [
            Tab(text: 'ALL'),
            Tab(text: 'UPCOMING'),
            Tab(text: 'COMPLETED'),
          ],
        ),
      ),
      body: logsAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) =>
            Center(child: Text('$e', style: AppTextStyles.bodyMedium)),
        data: (logs) {
          final upcoming  = logs.where((l) =>
              l.status == MaintenanceLogStatus.pending ||
              l.status == MaintenanceLogStatus.inProgress).toList();
          final completed = logs.where((l) =>
              l.status == MaintenanceLogStatus.completed).toList();

          return TabBarView(
            controller: _tabCtrl,
            children: [
              _LogList(logs: logs),
              _LogList(logs: upcoming, emptyLabel: 'No upcoming maintenance'),
              _LogList(logs: completed, emptyLabel: 'No completed logs yet'),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSheet(context),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        icon: const Icon(Icons.add_rounded),
        label: Text('ADD LOG',
            style: AppTextStyles.labelLarge
                .copyWith(color: AppColors.background, fontSize: 12)),
      ),
    );
  }

  void _showAddSheet(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddLogSheet(
        machineId:   widget.machineId ?? '',
        machineName: widget.machineName ?? '',
      ),
    );
  }
}

// ── Log list ──────────────────────────────────────────────────────────
class _LogList extends StatelessWidget {
  final List<MaintenanceLog> logs;
  final String emptyLabel;
  const _LogList({required this.logs, this.emptyLabel = 'No logs found'});

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.build_circle_outlined,
                size: 56, color: AppColors.textHint),
            const SizedBox(height: 16),
            Text(emptyLabel,
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: logs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _LogCard(log: logs[i]),
    );
  }
}

// ── Log card ──────────────────────────────────────────────────────────
class _LogCard extends ConsumerStatefulWidget {
  final MaintenanceLog log;
  const _LogCard({required this.log});

  @override
  ConsumerState<_LogCard> createState() => _LogCardState();
}

class _LogCardState extends ConsumerState<_LogCard> {
  bool _expanded = false;

  Color get _statusColor => switch (widget.log.status) {
        MaintenanceLogStatus.pending    => AppColors.warning,
        MaintenanceLogStatus.inProgress => AppColors.primary,
        MaintenanceLogStatus.completed  => AppColors.secondary,
        MaintenanceLogStatus.deferred   => AppColors.textSecondary,
      };

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => setState(() => _expanded = !_expanded),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _expanded
                  ? _statusColor.withOpacity(0.5)
                  : AppColors.outlineVariant,
            ),
          ),
          child: Column(
            children: [
              // Status bar
              Container(
                height: 3,
                decoration: BoxDecoration(
                  color: _statusColor,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(14)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: AppColors.warning.withOpacity(0.3)),
                        ),
                        child: Text(widget.log.type.label,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.warning,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            )),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(widget.log.machineName,
                            style: AppTextStyles.titleMedium,
                            overflow: TextOverflow.ellipsis),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: _statusColor.withOpacity(0.3)),
                        ),
                        child: Text(widget.log.status.label,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: _statusColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            )),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Text(widget.log.description,
                        style: AppTextStyles.bodyMedium,
                        maxLines: _expanded ? null : 2,
                        overflow: _expanded ? null : TextOverflow.ellipsis),
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 12, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(_fmtDate(widget.log.scheduledDate),
                          style: AppTextStyles.bodySmall
                              .copyWith(fontSize: 11)),
                      const SizedBox(width: 14),
                      const Icon(Icons.person_outline_rounded,
                          size: 12, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(widget.log.technicianName,
                          style: AppTextStyles.bodySmall
                              .copyWith(fontSize: 11)),
                      const Spacer(),
                      // Completion bar
                      if (widget.log.checklist.isNotEmpty) ...[
                        SizedBox(
                          width: 60,
                          child: LinearProgressIndicator(
                            value: widget.log.completionPercent,
                            backgroundColor: AppColors.outlineVariant,
                            color: _statusColor,
                            minHeight: 3,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${(widget.log.completionPercent * 100).toInt()}%',
                          style: AppTextStyles.bodySmall
                              .copyWith(fontSize: 10, color: _statusColor),
                        ),
                      ],
                    ]),

                    // Expanded checklist
                    if (_expanded && widget.log.checklist.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.outlineVariant),
                      const SizedBox(height: 10),
                      Text('CHECKLIST',
                          style: AppTextStyles.bodySmall.copyWith(
                              letterSpacing: 1.5,
                              color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      ...widget.log.checklist.asMap().entries.map((e) {
                        final idx  = e.key;
                        final item = e.value;
                        final done = idx < widget.log.checklistDone.length
                            ? widget.log.checklistDone[idx]
                            : false;
                        return GestureDetector(
                          onTap: () => ref
                              .read(maintenanceNotifierProvider.notifier)
                              .toggleItem(widget.log.id, idx, !done,
                                  widget.log.checklistDone),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 20, height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: done
                                      ? AppColors.secondary.withOpacity(0.2)
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: done
                                        ? AppColors.secondary
                                        : AppColors.outlineVariant,
                                    width: 1.5,
                                  ),
                                ),
                                child: done
                                    ? const Icon(Icons.check_rounded,
                                        size: 12, color: AppColors.secondary)
                                    : null,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: done
                                        ? AppColors.textSecondary
                                        : AppColors.textPrimary,
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                            ]),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      // Mark complete button
                      if (widget.log.status != MaintenanceLogStatus.completed)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => ref
                                .read(maintenanceNotifierProvider.notifier)
                                .updateStatus(widget.log.id,
                                    MaintenanceLogStatus.completed),
                            icon: const Icon(Icons.check_circle_outline,
                                size: 16),
                            label: const Text('Mark Complete'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.secondary,
                              side: const BorderSide(
                                  color: AppColors.secondary),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 8),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} '
      '${_months[d.month - 1]} ${d.year}';

  static const _months = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec',
  ];
}

// ── Add log bottom sheet ──────────────────────────────────────────────
class _AddLogSheet extends ConsumerStatefulWidget {
  final String machineId;
  final String machineName;
  const _AddLogSheet({required this.machineId, required this.machineName});

  @override
  ConsumerState<_AddLogSheet> createState() => _AddLogSheetState();
}

class _AddLogSheetState extends ConsumerState<_AddLogSheet> {
  final _descCtrl   = TextEditingController();
  final _notesCtrl  = TextEditingController();
  final _itemCtrl   = TextEditingController();
  MaintenanceType _type = MaintenanceType.preventive;
  DateTime _scheduledDate = DateTime.now().add(const Duration(days: 7));
  int _durationMinutes = 120;
  final List<String> _checklist = [];

  @override
  void dispose() {
    _descCtrl.dispose();
    _notesCtrl.dispose();
    _itemCtrl.dispose();
    super.dispose();
  }

  void _addChecklistItem() {
    if (_itemCtrl.text.trim().isEmpty) return;
    setState(() {
      _checklist.add(_itemCtrl.text.trim());
      _itemCtrl.clear();
    });
  }

  void _submit() {
    if (_descCtrl.text.trim().isEmpty) return;
    final user = ref.read(currentUserProvider);
    final log = MaintenanceLog(
      id:              '',
      machineId:       widget.machineId,
      machineName:     widget.machineName,
      technicianId:    user?.uid ?? '',
      technicianName:  user?.displayName ?? 'Unknown',
      type:            _type,
      status:          MaintenanceLogStatus.pending,
      description:     _descCtrl.text.trim(),
      checklist:       _checklist,
      checklistDone:   List.filled(_checklist.length, false),
      scheduledDate:   _scheduledDate,
      durationMinutes: _durationMinutes,
      notes:           _notesCtrl.text.trim().isEmpty
          ? null
          : _notesCtrl.text.trim(),
      createdAt:       DateTime.now(),
    );
    ref.read(maintenanceNotifierProvider.notifier).create(
      log,
      onSuccess: (_) => Navigator.pop(context),
      onError: (msg) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(maintenanceNotifierProvider).isLoading;
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.97,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: AppColors.outlineVariant)),
        ),
        child: Column(
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text('ADD MAINTENANCE LOG',
                      style: AppTextStyles.headlineMedium
                          .copyWith(letterSpacing: 1.5)),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.outlineVariant),
            Expanded(
              child: SingleChildScrollView(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Type selector
                    _FieldLabel('Maintenance Type'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8, runSpacing: 8,
                      children: MaintenanceType.values.map((t) {
                        final sel = t == _type;
                        return GestureDetector(
                          onTap: () => setState(() => _type = t),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: sel
                                  ? AppColors.warning.withOpacity(0.12)
                                  : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: sel
                                    ? AppColors.warning
                                    : AppColors.outlineVariant,
                                width: sel ? 1.5 : 1,
                              ),
                            ),
                            child: Text(t.label,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: sel
                                      ? AppColors.warning
                                      : AppColors.textSecondary,
                                  fontWeight: sel
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                )),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Description
                    AppTextField(
                      label: 'Description',
                      hint: 'e.g. Quarterly bearing lubrication service',
                      controller: _descCtrl,
                      prefixIcon: Icons.description_outlined,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),

                    // Scheduled date
                    _FieldLabel('Scheduled Date'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: _scheduledDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                          builder: (ctx, child) => Theme(
                            data: Theme.of(ctx).copyWith(
                              colorScheme: const ColorScheme.dark(
                                  primary: AppColors.warning,
                                  surface: AppColors.surface),
                            ),
                            child: child!,
                          ),
                        );
                        if (d != null) setState(() => _scheduledDate = d);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Row(children: [
                          const Icon(Icons.calendar_today_outlined,
                              color: AppColors.textSecondary, size: 20),
                          const SizedBox(width: 12),
                          Text(
                            '${_scheduledDate.day.toString().padLeft(2, '0')} / '
                            '${_scheduledDate.month.toString().padLeft(2, '0')} / '
                            '${_scheduledDate.year}',
                            style: AppTextStyles.bodyLarge,
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Duration
                    _FieldLabel(
                        'Estimated Duration: ${_durationMinutes ~/ 60}h ${_durationMinutes % 60}m'),
                    Slider(
                      value: _durationMinutes.toDouble(),
                      min: 30, max: 480, divisions: 15,
                      activeColor: AppColors.warning,
                      inactiveColor: AppColors.outlineVariant,
                      onChanged: (v) =>
                          setState(() => _durationMinutes = v.toInt()),
                    ),
                    const SizedBox(height: 16),

                    // Checklist builder
                    _FieldLabel('Checklist Items'),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _itemCtrl,
                          style: AppTextStyles.bodyMedium,
                          decoration: InputDecoration(
                            hintText: 'Add checklist item…',
                            hintStyle: AppTextStyles.bodySmall,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: AppColors.outlineVariant),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: AppColors.outlineVariant),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: AppColors.warning),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                          ),
                          onSubmitted: (_) => _addChecklistItem(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _addChecklistItem,
                        child: Container(
                          width: 42, height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.warning.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: AppColors.warning.withOpacity(0.4)),
                          ),
                          child: const Icon(Icons.add_rounded,
                              color: AppColors.warning),
                        ),
                      ),
                    ]),
                    if (_checklist.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ..._checklist.asMap().entries.map((e) => Dismissible(
                        key: Key('${e.key}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) =>
                            setState(() => _checklist.removeAt(e.key)),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 16),
                          color: AppColors.critical.withOpacity(0.2),
                          child: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.critical),
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.outlineVariant),
                          ),
                          child: Row(children: [
                            const Icon(Icons.drag_indicator_rounded,
                                size: 16, color: AppColors.textSecondary),
                            const SizedBox(width: 8),
                            Text('${e.key + 1}. ${e.value}',
                                style: AppTextStyles.bodyMedium),
                          ]),
                        ),
                      )),
                    ],
                    const SizedBox(height: 16),

                    // Notes
                    AppTextField(
                      label: 'Notes (Optional)',
                      hint: 'Additional instructions or observations…',
                      controller: _notesCtrl,
                      prefixIcon: Icons.notes_rounded,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 24),

                    CyberButton(
                      label: 'Create Work Order',
                      color: AppColors.warning,
                      loading: isLoading,
                      icon: Icons.build_circle_outlined,
                      onTap: isLoading ? null : _submit,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: AppTextStyles.bodySmall.copyWith(
          letterSpacing: 1.2,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      );
}
