import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../domain/entities/machine_entity.dart';
import '../providers/machine_provider.dart';
import '../widgets/machine_status_badge.dart';

class MachineListScreen extends ConsumerStatefulWidget {
  const MachineListScreen({super.key});

  @override
  ConsumerState<MachineListScreen> createState() => _MachineListScreenState();
}

class _MachineListScreenState extends ConsumerState<MachineListScreen>
    with SingleTickerProviderStateMixin {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  late TabController _tabCtrl;

  final _tabs = ['All', 'Healthy', 'Warning', 'Critical', 'Offline'];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _tabCtrl.addListener(() {
      final status = _tabCtrl.index == 0
          ? null
          : MachineStatus.values[_tabCtrl.index - 1];
      ref.read(machineFilterProvider.notifier).state = status;
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final machinesAsync = ref.watch(filteredMachinesProvider);
    final countsAsync   = ref.watch(machineStatusCountsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (ctx, inner) => [
          // ── App bar ──────────────────────────────────────────────
          SliverAppBar(
            pinned: true,
            floating: true,
            backgroundColor: AppColors.surfaceContainer,
            title: Text('MACHINE REGISTRY',
                style: AppTextStyles.titleLarge),
            actions: [
              IconButton(
                onPressed: () => _showQrScanner(context),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                tooltip: 'Scan QR',
              ),
              IconButton(
                onPressed: () => _showAddMachineSheet(context),
                icon: const Icon(Icons.add_rounded),
                tooltip: 'Add Machine',
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(100),
              child: Column(
                children: [
                  // Search bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: _SearchBar(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                  ),
                  // Tab bar
                  TabBar(
                    controller: _tabCtrl,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    indicatorColor: AppColors.primary,
                    indicatorSize: TabBarIndicatorSize.label,
                    labelStyle: AppTextStyles.bodySmall
                        .copyWith(fontWeight: FontWeight.w700, letterSpacing: 1),
                    unselectedLabelStyle: AppTextStyles.bodySmall,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.textSecondary,
                    dividerColor: AppColors.outlineVariant,
                    tabs: _tabs.map((t) => Tab(text: t)).toList(),
                  ),
                ],
              ),
            ),
          ),

          // ── Status counts row ─────────────────────────────────────
          SliverToBoxAdapter(
            child: countsAsync.when(
              data: (counts) => _StatusSummaryRow(counts: counts),
              loading: () => const SizedBox(height: 72,
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),
        ],
        body: machinesAsync.when(
          loading: () => const _MachineListSkeleton(),
          error: (e, _) => _ErrorState(message: e.toString()),
          data: (machines) {
            final filtered = _searchQuery.isEmpty
                ? machines
                : machines.where((m) =>
                    m.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                    m.location.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                    m.type.displayName.toLowerCase().contains(_searchQuery.toLowerCase()),
                  ).toList();

            if (filtered.isEmpty) return const _EmptyState();

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _MachineCard(
                machine: filtered[i],
                onTap: () => context.push(
                    '${RouteNames.machines}/${filtered[i].id}'),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMachineSheet(context),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        icon: const Icon(Icons.add_rounded),
        label: Text('ADD MACHINE',
            style: AppTextStyles.labelLarge.copyWith(
                color: AppColors.background, fontSize: 12)),
      ),
    );
  }

  void _showQrScanner(BuildContext ctx) {
    // Navigates to QR scanner — wired in Phase 2
    ScaffoldMessenger.of(ctx).showSnackBar(
      const SnackBar(content: Text('QR Scanner launching…')),
    );
  }

  void _showAddMachineSheet(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddMachineSheet(),
    );
  }
}

// ── Search bar ────────────────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final void Function(String) onChanged;
  const _SearchBar({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    decoration: BoxDecoration(
      color: AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.outlineVariant),
    ),
    child: TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: 'Search machines, locations…',
        hintStyle: AppTextStyles.bodySmall,
        prefixIcon: const Icon(Icons.search_rounded,
            color: AppColors.textSecondary, size: 20),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                onPressed: () { controller.clear(); onChanged(''); },
                icon: const Icon(Icons.close_rounded,
                    color: AppColors.textSecondary, size: 18))
            : null,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
      ),
    ),
  );
}

// ── Status summary row ────────────────────────────────────────────────
class _StatusSummaryRow extends StatelessWidget {
  final Map<String, int> counts;
  const _StatusSummaryRow({required this.counts});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    color: AppColors.surface,
    child: Row(
      children: [
        _SummaryChip(label: 'Total', value: counts['total'] ?? 0,
            color: AppColors.primary),
        const SizedBox(width: 8),
        _SummaryChip(label: 'OK', value: counts['healthy'] ?? 0,
            color: AppColors.secondary),
        const SizedBox(width: 8),
        _SummaryChip(label: 'Warn', value: counts['warning'] ?? 0,
            color: AppColors.warning),
        const SizedBox(width: 8),
        _SummaryChip(label: 'Crit', value: counts['critical'] ?? 0,
            color: AppColors.critical),
        const Spacer(),
        Text('Last sync: just now',
            style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
      ],
    ),
  );
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _SummaryChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withOpacity(0.3)),
    ),
    child: Row(
      children: [
        Text('$value',
            style: AppTextStyles.titleMedium.copyWith(color: color)),
        const SizedBox(width: 4),
        Text(label,
            style: AppTextStyles.bodySmall
                .copyWith(fontSize: 10, color: color.withOpacity(0.8))),
      ],
    ),
  );
}

// ── Machine Card ──────────────────────────────────────────────────────
class _MachineCard extends StatelessWidget {
  final MachineEntity machine;
  final VoidCallback onTap;
  const _MachineCard({required this.machine, required this.onTap});

  Color get _statusColor => switch (machine.status) {
    MachineStatus.healthy  => AppColors.secondary,
    MachineStatus.warning  => AppColors.warning,
    MachineStatus.critical => AppColors.critical,
    MachineStatus.offline  => AppColors.textSecondary,
  };

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: machine.status == MachineStatus.critical
              ? AppColors.critical.withOpacity(0.4)
              : AppColors.outlineVariant,
        ),
        boxShadow: machine.status == MachineStatus.critical
            ? [BoxShadow(
                color: AppColors.critical.withOpacity(0.1),
                blurRadius: 12)]
            : null,
      ),
      child: Column(
        children: [
          // ── Header strip ─────────────────────────────────────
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
              children: [
                Row(
                  children: [
                    // Machine type icon
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: _statusColor.withOpacity(0.1),
                        border: Border.all(
                            color: _statusColor.withOpacity(0.3)),
                      ),
                      child: Center(
                        child: MachineTypeIcon(
                            type: machine.type,
                            size: 24,
                            color: _statusColor),
                      ),
                    ),
                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(machine.name,
                                    style: AppTextStyles.titleLarge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                              ),
                              MachineStatusBadge(status: machine.status),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(machine.type.displayName,
                              style: AppTextStyles.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textSecondary),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(color: AppColors.outlineVariant, height: 1),
                const SizedBox(height: 10),

                // ── Metadata row ──────────────────────────────
                Row(
                  children: [
                    _MetaTag(
                        icon: Icons.location_on_outlined,
                        label: machine.location),
                    const SizedBox(width: 12),
                    _MetaTag(
                        icon: Icons.calendar_today_outlined,
                        label: _formatDate(machine.installationDate)),
                    const Spacer(),
                    if (machine.status == MachineStatus.critical)
                      PulsingDot(color: AppColors.critical, size: 8),
                    if (machine.status == MachineStatus.warning)
                      PulsingDot(color: AppColors.warning, size: 8),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class _MetaTag extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: AppColors.textSecondary),
      const SizedBox(width: 4),
      Text(label,
          style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
          maxLines: 1,
          overflow: TextOverflow.ellipsis),
    ],
  );
}

// ── Add Machine Bottom Sheet ──────────────────────────────────────────
class _AddMachineSheet extends ConsumerStatefulWidget {
  const _AddMachineSheet();

  @override
  ConsumerState<_AddMachineSheet> createState() => _AddMachineSheetState();
}

class _AddMachineSheetState extends ConsumerState<_AddMachineSheet> {
  final _formKey      = GlobalKey<FormState>();
  final _nameCtrl     = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _descCtrl     = TextEditingController();
  MachineType _selectedType = MachineType.motor;
  DateTime _installDate = DateTime.now();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final machine = MachineEntity(
      id: '',
      name: _nameCtrl.text.trim(),
      type: _selectedType,
      location: _locationCtrl.text.trim(),
      installationDate: _installDate,
      createdAt: DateTime.now(),
      description: _descCtrl.text.trim().isEmpty
          ? null
          : _descCtrl.text.trim(),
    );
    ref.read(machineNotifierProvider.notifier).create(
      machine,
      onSuccess: (id) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Machine added (ID: $id)'),
          backgroundColor: AppColors.surfaceVariant,
        ));
      },
      onError: (msg) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.critical),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(machineNotifierProvider).isLoading;
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.97,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: AppColors.outlineVariant)),
        ),
        child: Column(
          children: [
            // Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text('ADD MACHINE',
                      style: AppTextStyles.headlineMedium
                          .copyWith(letterSpacing: 2)),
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
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Machine name
                      _FormLabel('Machine Name'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameCtrl,
                        style: AppTextStyles.bodyLarge,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Lathe Machine #3',
                          prefixIcon: Icon(Icons.precision_manufacturing_outlined,
                              size: 20),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Name is required'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Machine type
                      _FormLabel('Machine Type'),
                      const SizedBox(height: 6),
                      _MachineTypeSelector(
                        selected: _selectedType,
                        onChanged: (t) => setState(() => _selectedType = t),
                      ),
                      const SizedBox(height: 16),

                      // Location
                      _FormLabel('Location / Zone'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _locationCtrl,
                        style: AppTextStyles.bodyLarge,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Shop Floor A, Bay 3',
                          prefixIcon:
                              Icon(Icons.location_on_outlined, size: 20),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Location is required'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Install date
                      _FormLabel('Installation Date'),
                      const SizedBox(height: 6),
                      _DatePickerField(
                        value: _installDate,
                        onChanged: (d) => setState(() => _installDate = d),
                      ),
                      const SizedBox(height: 16),

                      // Description
                      _FormLabel('Description (Optional)'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _descCtrl,
                        style: AppTextStyles.bodyLarge,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Notes about this machine…',
                          prefixIcon:
                              Icon(Icons.notes_rounded, size: 20),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 28),

                      CyberButton(
                        label: 'Add Machine',
                        loading: isLoading,
                        onTap: isLoading ? null : _submit,
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  final String text;
  const _FormLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: AppTextStyles.bodySmall.copyWith(
        letterSpacing: 1.2,
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w600),
  );
}

class _MachineTypeSelector extends StatelessWidget {
  final MachineType selected;
  final void Function(MachineType) onChanged;
  const _MachineTypeSelector(
      {required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: MachineType.values.map((t) {
      final isSelected = t == selected;
      return GestureDetector(
        onTap: () => onChanged(t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withOpacity(0.12)
                : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : AppColors.outlineVariant,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Text(t.displayName,
              style: AppTextStyles.bodySmall.copyWith(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.textSecondary,
                fontWeight: isSelected
                    ? FontWeight.w700
                    : FontWeight.w400,
              )),
        ),
      );
    }).toList(),
  );
}

class _DatePickerField extends StatelessWidget {
  final DateTime value;
  final void Function(DateTime) onChanged;
  const _DatePickerField(
      {required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () async {
      final picked = await showDatePicker(
        context: context,
        initialDate: value,
        firstDate: DateTime(2000),
        lastDate: DateTime.now(),
        builder: (ctx, child) => Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        ),
      );
      if (picked != null) onChanged(picked);
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_outlined,
              color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 12),
          Text(
            '${value.day.toString().padLeft(2, '0')} / '
            '${value.month.toString().padLeft(2, '0')} / '
            '${value.year}',
            style: AppTextStyles.bodyLarge,
          ),
          const Spacer(),
          const Icon(Icons.edit_outlined,
              color: AppColors.textSecondary, size: 16),
        ],
      ),
    ),
  );
}

// ── Skeleton loader ───────────────────────────────────────────────────
class _MachineListSkeleton extends StatelessWidget {
  const _MachineListSkeleton();
  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.all(16),
    itemCount: 5,
    separatorBuilder: (_, __) => const SizedBox(height: 10),
    itemBuilder: (_, __) => Container(
      height: 110,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
    ),
  );
}

// ── Empty state ───────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.precision_manufacturing_outlined,
            size: 56, color: AppColors.textHint),
        const SizedBox(height: 16),
        Text('No machines found',
            style: AppTextStyles.headlineMedium
                .copyWith(color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        Text('Add your first machine using the button below',
            style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
      ],
    ),
  );
}

// ── Error state ───────────────────────────────────────────────────────
class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.error_outline_rounded,
            size: 48, color: AppColors.critical),
        const SizedBox(height: 12),
        Text('Failed to load machines',
            style: AppTextStyles.headlineMedium),
        const SizedBox(height: 8),
        Text(message,
            style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
      ],
    ),
  );
}
