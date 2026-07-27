import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/api_key_service.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _apiKeyCtrl = TextEditingController();
  bool _obscureKey  = true;
  bool _saving      = false;

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apiKey = ref.watch(apiKeyProvider);
    final hasKey = apiKey != null && apiKey.isNotEmpty;
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainer,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: AppColors.textPrimary),
        ),
        title: Text('SETTINGS',
            style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.textPrimary,
                letterSpacing: 2,
                fontWeight: FontWeight.w700)),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Account
          _SectionHeader('ACCOUNT'),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary.withOpacity(0.15),
                child: Text(
                  (user?.displayName ?? user?.email ?? 'U')[0].toUpperCase(),
                  style: AppTextStyles.headlineMedium
                      .copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.displayName ?? 'User',
                        style: AppTextStyles.titleMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600)),
                    Text(user?.email ?? '',
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary, fontSize: 12)),
                    Text(user?.role ?? 'technician',
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ]),
          ),
          const SizedBox(height: 24),

          // AI Copilot API key
          _SectionHeader('AI COPILOT'),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.vpn_key_rounded,
                      color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  Text('Groq API Key',
                      style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: hasKey
                          ? AppColors.secondary.withOpacity(0.15)
                          : AppColors.warning.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: hasKey
                            ? AppColors.secondary.withOpacity(0.5)
                            : AppColors.warning.withOpacity(0.5),
                      ),
                    ),
                    child: Text(
                      hasKey ? 'ACTIVE' : 'NOT SET',
                      style: AppTextStyles.bodySmall.copyWith(
                          color: hasKey
                              ? AppColors.secondary
                              : AppColors.warning,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8),
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                Text(
                  hasKey
                      ? 'API key configured. Copilot uses Groq for real-time AI responses.'
                      : 'Add your Groq API key to enable full AI responses. Without it, offline fallback responses are used.',
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.4),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _apiKeyCtrl,
                  obscureText: _obscureKey,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontFamily: 'monospace'),
                  decoration: InputDecoration(
                    hintText: hasKey
                        ? '••••••••••••••••••••'
                        : 'Paste your Groq API key...',
                    hintStyle: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textHint, fontSize: 12),
                    filled: true,
                    fillColor: AppColors.background,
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
                      borderSide: const BorderSide(
                          color: AppColors.primary, width: 1.5),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.textSecondary,
                        size: 18,
                      ),
                      onPressed: () =>
                          setState(() => _obscureKey = !_obscureKey),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: CyberButton(
                      label: _saving ? 'Saving...' : 'Save Key',
                      icon: Icons.save_rounded,
                      loading: _saving,
                      onTap: _saving ? null : _saveKey,
                    ),
                  ),
                  if (hasKey) ...[
                    const SizedBox(width: 10),
                    CyberButton(
                      label: 'Remove',
                      icon: Icons.delete_outline_rounded,
                      outlined: true,
                      color: AppColors.critical,
                      onTap: _removeKey,
                    ),
                  ],
                ]),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(const ClipboardData(
                        text: 'https://console.groq.com/'));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('URL copied: console.groq.com')));
                  },
                  child: Text(
                    'Get a free API key at console.groq.com',
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary,
                        fontSize: 12,
                        decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Notifications
          _SectionHeader('NOTIFICATIONS'),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _ToggleTile(
                icon: Icons.notifications_active_rounded,
                label: 'Critical Alerts',
                subtitle: 'Notify on critical sensor thresholds',
                value: true,
                onChanged: (_) {},
              ),
              const Divider(color: AppColors.outlineVariant, height: 16),
              _ToggleTile(
                icon: Icons.warning_amber_rounded,
                label: 'Warning Alerts',
                subtitle: 'Notify on warning sensor thresholds',
                value: true,
                onChanged: (_) {},
              ),
              const Divider(color: AppColors.outlineVariant, height: 16),
              _ToggleTile(
                icon: Icons.build_circle_outlined,
                label: 'Maintenance Due',
                subtitle: 'Notify when maintenance is overdue',
                value: true,
                onChanged: (_) {},
              ),
            ]),
          ),
          const SizedBox(height: 24),

          // MQTT
          _SectionHeader('MQTT'),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _InfoRow('Broker', 'test.mosquitto.org'),
              _InfoRow('Port', '1883'),
              _InfoRow('Topic', 'predictx/sensors/#'),
              _InfoRow('Config', 'lib/services/mqtt_service.dart'),
            ]),
          ),
          const SizedBox(height: 24),

          // About
          _SectionHeader('ABOUT'),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _InfoRow('App', 'PredictX'),
              _InfoRow('Version', '1.0.0'),
              _InfoRow('Phase', '5 — Advanced AI'),
            ]),
          ),
          const SizedBox(height: 24),

          // Sign out
          CyberButton(
            label: 'Sign Out',
            icon: Icons.logout_rounded,
            outlined: true,
            color: AppColors.critical,
            onTap: () async {
              await ref
                  .read(authNotifierProvider.notifier)
                  .logout();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Future<void> _saveKey() async {
    final key = _apiKeyCtrl.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter an API key')));
      return;
    }

    setState(() => _saving = true);
    await ref.read(apiKeyProvider.notifier).saveKey(key);
    _apiKeyCtrl.clear();
    setState(() => _saving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('API key saved securely'),
          backgroundColor: AppColors.secondary));
    }
  }

  Future<void> _removeKey() async {
    await ref.read(apiKeyProvider.notifier).clearKey();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('API key removed')));
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Text(text,
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  letterSpacing: 2,
                  fontSize: 11)),
          const SizedBox(width: 10),
          const Expanded(child: NeonDivider()),
        ]),
      );
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          SizedBox(
            width: 80,
            child: Text(label,
                style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary, fontSize: 12)),
          ),
          Expanded(
            child: Text(value,
                style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12)),
          ),
        ]),
      );
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String label, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.textPrimary, fontSize: 13)),
              Text(subtitle,
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary, fontSize: 11)),
            ],
          ),
        ),
        Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primary),
      ]);
}