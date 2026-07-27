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

class MachineDetailScreen extends ConsumerWidget {
  final String machineId;
  const MachineDetailScreen({super.key, required this.machineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final machineAsync = ref.watch(machineByIdProvider(machineId));

    return machineAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(backgroundColor: AppColors.surfaceContainer),
        body: Center(child: Text('Error: $e',
            style: AppTextStyles.bodyMedium)),
      ),
      data: (machine) {
        if (machine == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(backgroundColor: AppColors.surfaceContainer),
            body: const Center(child: Text('Machine not found')),
          );
        }
        return _MachineDetailBody(machine: machine);
      },
    );
  }
}

class _MachineDetailBody extends ConsumerWidget {
  final MachineEntity machine;
  const _MachineDetailBody({required this.machine});

  Color get _statusColor => switch (machine.status) {
        MachineStatus.healthy  => AppColors.secondary,
        MachineStatus.warning  => AppColors.warning,
        MachineStatus.critical => AppColors.critical,
        MachineStatus.offline  => AppColors.textSecondary,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── Hero app bar ─────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.surface,
            leading: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            ),
            actions: [
              IconButton(
                onPressed: () => _showEditSheet(context, ref),
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              IconButton(
                onPressed: () => _confirmDelete(context, ref),
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 20, color: AppColors.critical),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _HeroHeader(machine: machine, statusColor: _statusColor),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([

                // ── Quick action buttons ───────────────────────────
                _QuickActions(machine: machine),
                const SizedBox(height: 20),

                // ── Machine info card ──────────────────────────────
                _SectionHeader(title: 'MACHINE INFORMATION'),
                const SizedBox(height: 10),
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _InfoRow(label: 'Machine ID',  value: machine.id,
                          icon: Icons.fingerprint_rounded),
                      _divider(),
                      _InfoRow(label: 'Type',        value: machine.type.displayName,
                          icon: Icons.category_outlined),
                      _divider(),
                      _InfoRow(label: 'Location',    value: machine.location,
                          icon: Icons.location_on_outlined),
                      _divider(),
                      _InfoRow(
                        label: 'Installed',
                        value: _fmtDate(machine.installationDate),
                        icon: Icons.calendar_today_outlined,
                      ),
                      if (machine.lastMaintenanceDate != null) ...[
                        _divider(),
                        _InfoRow(
                          label: 'Last Maintenance',
                          value: _fmtDate(machine.lastMaintenanceDate!),
                          icon: Icons.build_circle_outlined,
                        ),
                      ],
                      if (machine.description != null &&
                          machine.description!.isNotEmpty) ...[
                        _divider(),
                        _InfoRow(
                          label: 'Description',
                          value: machine.description!,
                          icon: Icons.notes_rounded,
                          multiline: true,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Sensor IDs ─────────────────────────────────────
                _SectionHeader(title: 'SENSOR CONFIGURATION'),
                const SizedBox(height: 10),
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _SensorIdRow(
                        label: 'Temperature Sensor',
                        sensorId: machine.temperatureSensorId,
                        icon: Icons.thermostat_rounded,
                        color: AppColors.critical,
                      ),
                      _divider(),
                      _SensorIdRow(
                        label: 'Vibration Sensor',
                        sensorId: machine.vibrationSensorId,
                        icon: Icons.waves_rounded,
                        color: AppColors.warning,
                      ),
                      _divider(),
                      _SensorIdRow(
                        label: 'RPM Sensor',
                        sensorId: machine.rpmSensorId,
                        icon: Icons.rotate_right_rounded,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── QR code ────────────────────────────────────────
                if (machine.qrCode != null) ...[
                  _SectionHeader(title: 'QR IDENTIFICATION'),
                  const SizedBox(height: 10),
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.qr_code_2_rounded,
                              size: 60, color: Colors.black),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('QR Code',
                                  style: AppTextStyles.titleMedium),
                              const SizedBox(height: 4),
                              Text(machine.qrCode!,
                                  style: AppTextStyles.monospace
                                      .copyWith(fontSize: 12)),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () {},
                                icon: const Icon(Icons.download_rounded,
                                    size: 16),
                                label: const Text('Download QR'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  textStyle: AppTextStyles.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Danger zone ────────────────────────────────────
                _SectionHeader(title: 'DANGER ZONE'),
                const SizedBox(height: 10),
                GlassCard(
                  borderColor: AppColors.critical.withOpacity(0.3),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Delete Machine',
                          style: AppTextStyles.titleMedium
                              .copyWith(color: AppColors.critical)),
                      const SizedBox(height: 4),
                      Text(
                        'Permanently removes this machine and all its sensor data. This action cannot be undone.',
                        style: AppTextStyles.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      CyberButton(
                        label: 'Delete Machine',
                        color: AppColors.critical,
                        outlined: true,
                        icon: Icons.delete_forever_rounded,
                        onTap: () => _confirmDelete(context, ref),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 80),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Divider(color: AppColors.outlineVariant, height: 1),
      );

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';

  static const _months = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec'
  ];

  void _showEditSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainer,
      builder: (_) => _EditMachineSheet(machine: machine),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Machine',
            style: AppTextStyles.headlineMedium
                .copyWith(color: AppColors.critical)),
        content: Text(
          'Are you sure you want to delete "${machine.name}"?\nThis cannot be undone.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.critical),
            onPressed: () {
              ref.read(machineNotifierProvider.notifier).delete(
                machine.id,
                onSuccess: () {
                  Navigator.pop(context);
                  context.pop();
                },
                onError: (msg) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg)),
                  );
                },
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ── Hero header ───────────────────────────────────────────────────────
class _HeroHeader extends StatelessWidget {
  final MachineEntity machine;
  final Color statusColor;
  const _HeroHeader({required this.machine, required this.statusColor});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              statusColor.withOpacity(0.15),
              AppColors.surface,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: statusColor.withOpacity(0.12),
                        border:
                            Border.all(color: statusColor.withOpacity(0.4)),
                      ),
                      child: Center(
                        child: MachineTypeIcon(
                            type: machine.type,
                            size: 28,
                            color: statusColor),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(machine.name,
                              style: AppTextStyles.headlineLarge,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Row(children: [
                            Text(machine.type.displayName,
                                style: AppTextStyles.bodySmall),
                            const SizedBox(width: 10),
                            MachineStatusBadge(status: machine.status),
                          ]),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(children: [
                  const Icon(Icons.location_on_outlined,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(machine.location, style: AppTextStyles.bodySmall),
                  const Spacer(),
                  const Icon(Icons.access_time_rounded,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text('Since ${machine.installationDate.year}',
                      style: AppTextStyles.bodySmall),
                ]),
              ],
            ),
          ),
        ),
      );
}

// ── Quick actions bar ─────────────────────────────────────────────────
class _QuickActions extends StatelessWidget {
  final MachineEntity machine;
  const _QuickActions({required this.machine});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          _ActionBtn(
            icon: Icons.sensors_rounded,
            label: 'Sensors',
            color: AppColors.primary,
            onTap: () => context.push(
                '${RouteNames.sensorMonitor.replaceAll(':id', machine.id)}'),
          ),
          const SizedBox(width: 8),
          _ActionBtn(
            icon: Icons.psychology_rounded,
            label: 'Predict',
            color: AppColors.secondary,
            onTap: () => context.push(
                '${RouteNames.prediction.replaceAll(':id', machine.id)}'),
          ),
          const SizedBox(width: 8),
          _ActionBtn(
            icon: Icons.view_in_ar_rounded,
            label: 'AR Scan',
            color: const Color(0xFF8B5CF6),
            onTap: () => context.push(
                '${RouteNames.arInspection.replaceAll(':id', machine.id)}'),
          ),
          const SizedBox(width: 8),
          _ActionBtn(
            icon: Icons.camera_alt_outlined,
            label: 'Defect',
            color: AppColors.critical,
            onTap: () => context.push(RouteNames.defectScan),
          ),
        ],
      );
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn({required this.icon, required this.label,
      required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 5),
                Text(label,
                    style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 10,
                        color: color,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );
}

// ── Info row ──────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool multiline;
  const _InfoRow({required this.label, required this.value,
      required this.icon, this.multiline = false});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: multiline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Text(label,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textSecondary, fontSize: 12)),
          const Spacer(),
          Flexible(
            child: Text(value,
                style: AppTextStyles.titleMedium.copyWith(fontSize: 13),
                textAlign: TextAlign.end,
                maxLines: multiline ? 4 : 1,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      );
}

// ── Sensor ID row ─────────────────────────────────────────────────────
class _SensorIdRow extends StatelessWidget {
  final String label;
  final String? sensorId;
  final IconData icon;
  final Color color;
  const _SensorIdRow({required this.label, required this.sensorId,
      required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.1),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(sensorId ?? 'Not configured',
                    style: sensorId != null
                        ? AppTextStyles.monospace.copyWith(fontSize: 11)
                        : AppTextStyles.bodySmall
                            .copyWith(color: AppColors.textHint)),
              ],
            ),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sensorId != null
                  ? AppColors.secondary
                  : AppColors.textHint,
            ),
          ),
        ],
      );
}

// ── Section header ────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(title,
              style: AppTextStyles.bodySmall
                  .copyWith(letterSpacing: 2, color: AppColors.textSecondary)),
          const SizedBox(width: 10),
          const Expanded(child: NeonDivider()),
        ],
      );
}

// ── Edit machine bottom sheet ─────────────────────────────────────────
class _EditMachineSheet extends ConsumerStatefulWidget {
  final MachineEntity machine;
  const _EditMachineSheet({required this.machine});

  @override
  ConsumerState<_EditMachineSheet> createState() => _EditMachineSheetState();
}

class _EditMachineSheetState extends ConsumerState<_EditMachineSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _descCtrl;
  late MachineStatus _status;

  @override
  void initState() {
    super.initState();
    _nameCtrl     = TextEditingController(text: widget.machine.name);
    _locationCtrl = TextEditingController(text: widget.machine.location);
    _descCtrl     = TextEditingController(
        text: widget.machine.description ?? '');
    _status = widget.machine.status;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _save() {
    ref.read(machineNotifierProvider.notifier).update(
      widget.machine.id,
      {
        'name': _nameCtrl.text.trim(),
        'location': _locationCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'status': _status.name,
      },
      onSuccess: () => Navigator.pop(context),
      onError: (msg) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(machineNotifierProvider).isLoading;
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: AppColors.outlineVariant)),
        ),
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          controller: ctrl,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text('EDIT MACHINE',
                  style: AppTextStyles.headlineMedium
                      .copyWith(letterSpacing: 2)),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameCtrl,
                style: AppTextStyles.bodyLarge,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _locationCtrl,
                style: AppTextStyles.bodyLarge,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descCtrl,
                style: AppTextStyles.bodyLarge,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 16),
              Text('STATUS',
                  style: AppTextStyles.bodySmall
                      .copyWith(letterSpacing: 1.5,
                          color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: MachineStatus.values.map((s) {
                  final color = switch (s) {
                    MachineStatus.healthy  => AppColors.secondary,
                    MachineStatus.warning  => AppColors.warning,
                    MachineStatus.critical => AppColors.critical,
                    MachineStatus.offline  => AppColors.textSecondary,
                  };
                  final sel = s == _status;
                  return ChoiceChip(
                    label: Text(s.label),
                    selected: sel,
                    onSelected: (_) => setState(() => _status = s),
                    selectedColor: color.withOpacity(0.2),
                    labelStyle: AppTextStyles.bodySmall.copyWith(
                        color: sel ? color : AppColors.textSecondary),
                    side: BorderSide(
                        color: sel ? color : AppColors.outlineVariant),
                    backgroundColor: AppColors.surfaceVariant,
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              CyberButton(
                  label: 'Save Changes',
                  loading: isLoading,
                  onTap: isLoading ? null : _save),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
