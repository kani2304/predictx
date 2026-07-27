import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';

// ── Alert model ───────────────────────────────────────────────────────
class AlertModel {
  final String id;
  final String machineId;
  final String type;
  final String severity;
  final String message;
  final DateTime timestamp;
  final bool acknowledged;

  const AlertModel({
    required this.id,
    required this.machineId,
    required this.type,
    required this.severity,
    required this.message,
    required this.timestamp,
    required this.acknowledged,
  });

  factory AlertModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AlertModel(
      id:           doc.id,
      machineId:    d['machineId'] ?? '',
      type:         d['type'] ?? 'info',
      severity:     d['severity'] ?? 'info',
      message:      d['message'] ?? '',
      timestamp:    (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      acknowledged: d['acknowledged'] ?? false,
    );
  }
}

// ── Provider ──────────────────────────────────────────────────────────
final alertsStreamProvider = StreamProvider<List<AlertModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('alerts')
      .orderBy('timestamp', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map(AlertModel.fromDoc).toList());
});

final unreadCountProvider = Provider<int>((ref) {
  final alerts = ref.watch(alertsStreamProvider).valueOrNull ?? [];
  return alerts.where((a) => !a.acknowledged).length;
});

class NotificationCenterScreen extends ConsumerWidget {
  const NotificationCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsAsync = ref.watch(alertsStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainer,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: Text('NOTIFICATIONS',
            style: AppTextStyles.titleLarge.copyWith(letterSpacing: 2)),
        actions: [
          TextButton(
            onPressed: () => _markAllRead(context),
            child: Text('MARK ALL READ',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.primary, letterSpacing: 1)),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant),
        ),
      ),
      body: alertsAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
            child: Text('Error loading alerts',
                style: AppTextStyles.bodyMedium)),
        data: (alerts) {
          if (alerts.isEmpty) return const _EmptyNotifications();

          final unread = alerts.where((a) => !a.acknowledged).toList();
          final read   = alerts.where((a) => a.acknowledged).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (unread.isNotEmpty) ...[
                _GroupHeader(
                    label: 'NEW',
                    count: unread.length,
                    color: AppColors.primary),
                const SizedBox(height: 8),
                ...unread.map((a) => _AlertCard(alert: a)),
                const SizedBox(height: 16),
              ],
              if (read.isNotEmpty) ...[
                _GroupHeader(
                    label: 'EARLIER',
                    count: read.length,
                    color: AppColors.textSecondary),
                const SizedBox(height: 8),
                ...read.map((a) => _AlertCard(alert: a)),
              ],
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }

  void _markAllRead(BuildContext context) {
    final batch = FirebaseFirestore.instance.batch();
    FirebaseFirestore.instance
        .collection('alerts')
        .where('acknowledged', isEqualTo: false)
        .get()
        .then((snap) {
      for (final doc in snap.docs) {
        batch.update(doc.reference, {'acknowledged': true});
      }
      batch.commit();
    });
  }
}

// ── Alert card ────────────────────────────────────────────────────────
class _AlertCard extends StatelessWidget {
  final AlertModel alert;
  const _AlertCard({required this.alert});

  Color get _color => switch (alert.severity) {
        'critical' => AppColors.critical,
        'warning'  => AppColors.warning,
        'info'     => AppColors.primary,
        _          => AppColors.textSecondary,
      };

  IconData get _icon => switch (alert.type) {
        'temperature'     => Icons.thermostat_rounded,
        'vibration'       => Icons.waves_rounded,
        'rpm'             => Icons.rotate_right_rounded,
        'maintenance_due' => Icons.build_circle_outlined,
        'prediction'      => Icons.psychology_rounded,
        'sensor_offline'  => Icons.sensors_off_rounded,
        _                 => Icons.notification_important_rounded,
      };

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => _acknowledge(context),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: alert.acknowledged
                ? AppColors.surfaceVariant
                : _color.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: alert.acknowledged
                  ? AppColors.outlineVariant
                  : _color.withOpacity(0.35),
            ),
          ),
          child: Row(
            children: [
              // Left accent bar
              Container(
                width: 4,
                height: 72,
                decoration: BoxDecoration(
                  color: alert.acknowledged
                      ? AppColors.outlineVariant
                      : _color,
                  borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(12)),
                ),
              ),
              const SizedBox(width: 12),
              // Icon
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _color.withOpacity(0.12),
                ),
                child: Icon(_icon, color: _color, size: 18),
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(
                            alert.message,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontSize: 13,
                              color: alert.acknowledged
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!alert.acknowledged)
                          Container(
                            width: 8, height: 8,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _color,
                              boxShadow: [
                                BoxShadow(
                                    color: _color.withOpacity(0.5),
                                    blurRadius: 6)
                              ],
                            ),
                          ),
                      ]),
                      const SizedBox(height: 4),
                      Row(children: [
                        Text(_timeSince(alert.timestamp),
                            style: AppTextStyles.bodySmall
                                .copyWith(fontSize: 10)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: _color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            alert.severity.toUpperCase(),
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 9,
                              color: _color,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ),
      );

  void _acknowledge(BuildContext context) {
    if (alert.acknowledged) return;
    FirebaseFirestore.instance
        .collection('alerts')
        .doc(alert.id)
        .update({'acknowledged': true});
  }

  String _timeSince(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 60)  return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60)  return '${diff.inMinutes}m ago';
    if (diff.inHours   < 24)  return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _GroupHeader extends StatelessWidget {
  final String label;
  final int    count;
  final Color  color;
  const _GroupHeader({required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(label,
            style: AppTextStyles.bodySmall
                .copyWith(letterSpacing: 2, color: color)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text('$count',
              style: AppTextStyles.bodySmall
                  .copyWith(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 10),
        Expanded(child: NeonDivider(color: color.withOpacity(0.3))),
      ]);
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.notifications_none_rounded,
                size: 56, color: AppColors.textHint),
            const SizedBox(height: 16),
            Text('All clear!',
                style: AppTextStyles.headlineMedium
                    .copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Text('No alerts at this time',
                style: AppTextStyles.bodySmall),
          ],
        ),
      );
}
