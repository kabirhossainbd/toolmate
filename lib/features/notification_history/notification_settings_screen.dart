import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/app_ui.dart';
import '../../core/settings/app_settings_controller.dart';
import '../../core/style.dart';
import '../../core/widgets/app_motion.dart';
import 'notification_history_controller.dart';

const _accent = AppUi.brandCyan;

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  AppSettingsController get _settings => Get.find<AppSettingsController>();

  NotificationHistoryController? get _history {
    if (!Get.isRegistered<NotificationHistoryController>()) return null;
    return Get.find<NotificationHistoryController>();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subColor = isDark ? Colors.white60 : Colors.grey.shade600;

    return AppUi.gradientScaffold(
      context: context,
      appBar: AppBar(
        centerTitle: false,
        leadingWidth: 44,
        titleSpacing: 4,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: AppUi.accentGradient(_accent),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                'Notification Settings',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: openSansBold.copyWith(fontSize: 17, color: titleColor),
              ),
            ),
          ],
        ),
      ),
      body: Obx(() {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            _SectionHeader(label: 'CAPTURE & GROUPING'),
            const SizedBox(height: 8),
            _SettingsCard(
              children: [
                _tile(
                  context,
                  icon: Icons.workspaces_rounded,
                  iconColor: AppUi.brandCyan,
                  title: 'Group Notifications',
                  subtitle: 'Organize saved alerts grouped by each app',
                  titleColor: titleColor,
                  subColor: subColor,
                  trailing: Switch.adaptive(
                    value: _settings.groupNotifications.value,
                    activeTrackColor: _accent,
                    onChanged: _settings.setGroupNotifications,
                  ),
                ),
                _divider(isDark),
                _tile(
                  context,
                  icon: Icons.pause_circle_outline_rounded,
                  iconColor: AppUi.brandAmber,
                  title: 'Pause Notification Capture',
                  subtitle:
                      'Temporarily stop recording incoming notifications in history',
                  titleColor: titleColor,
                  subColor: subColor,
                  trailing: Switch.adaptive(
                    value: _settings.historyDisabled.value,
                    activeTrackColor: _accent,
                    onChanged: _settings.setHistoryDisabled,
                  ),
                ),
                _divider(isDark),
                _tile(
                  context,
                  icon: Icons.push_pin_outlined,
                  iconColor: AppUi.brandIndigo,
                  title: 'Save Ongoing Alerts',
                  subtitle:
                      'Record non-dismissible music/download/call alerts (may duplicate)',
                  titleColor: titleColor,
                  subColor: subColor,
                  trailing: Switch.adaptive(
                    value: _settings.saveOngoingNotifications.value,
                    activeTrackColor: _accent,
                    onChanged: _settings.setSaveOngoingNotifications,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _SectionHeader(label: 'STORAGE & RETENTION'),
            const SizedBox(height: 8),
            _SettingsCard(
              children: [
                _tile(
                  context,
                  icon: Icons.format_list_numbered_rounded,
                  iconColor: AppUi.brandDeep,
                  title: 'History Size Limit',
                  subtitle: 'Maximum saved notifications kept in history',
                  titleColor: titleColor,
                  subColor: subColor,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _settings.historySizeLabel(),
                      style: openSansNumeric.copyWith(
                        fontSize: 12,
                        color: _accent,
                      ),
                    ),
                  ),
                  onTap: () => _pickHistorySize(context),
                ),
                _divider(isDark),
                _tile(
                  context,
                  icon: Icons.auto_delete_outlined,
                  iconColor: AppUi.brandTeal,
                  title: 'Auto Delete Older Items',
                  subtitle: _settings.autoDeleteLabel(),
                  titleColor: titleColor,
                  subColor: subColor,
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: subColor,
                  ),
                  onTap: () => _pickAutoDelete(context),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _SectionHeader(label: 'MANAGE DATA'),
            const SizedBox(height: 8),
            _SettingsCard(
              children: [
                _tile(
                  context,
                  icon: Icons.delete_sweep_rounded,
                  iconColor: AppUi.brandCoral,
                  title: 'Clear All Notifications',
                  subtitle:
                      'Permanently remove all saved notification history',
                  titleColor: AppUi.brandCoral,
                  subColor: subColor,
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppUi.brandCoral,
                  ),
                  onTap: () => _confirmClear(context),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }

  Widget _divider(bool isDark) => Divider(
        height: 1,
        thickness: 0.6,
        indent: 64,
        color: isDark ? Colors.white10 : Colors.grey.shade200,
      );

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Color titleColor,
    required Color subColor,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: iconColor, size: 19),
      ),
      title: Text(
        title,
        style: openSansSemiBold.copyWith(fontSize: 14.5, color: titleColor),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          subtitle,
          style: openSansRegular.copyWith(fontSize: 12, height: 1.35, color: subColor),
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }

  void _pickHistorySize(BuildContext context) {
    _showChoiceSheet(
      context,
      title: 'History Size Limit',
      options: [
        for (final n in AppSettingsController.historySizeOptions)
          (n <= 0 ? 'Unlimited' : '$n items', n),
      ],
      selected: _settings.historySize.value,
      onPick: (value) {
        _settings.setHistorySize(value);
        _history?.applyRetention();
      },
    );
  }

  void _pickAutoDelete(BuildContext context) {
    _showChoiceSheet(
      context,
      title: 'Auto Delete',
      options: const [
        ('Never', 0),
        ('After 7 days', 7),
        ('After 30 days', 30),
        ('After 90 days', 90),
      ],
      selected: _settings.autoDeleteDays.value,
      onPick: (value) {
        _settings.setAutoDeleteDays(value);
        _history?.applyRetention();
      },
    );
  }

  void _showChoiceSheet(
    BuildContext context, {
    required String title,
    required List<(String, int)> options,
    required int selected,
    required void Function(int) onPick,
  }) {
    Get.bottomSheet(
      SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 18),
          decoration: BoxDecoration(
            color: AppUi.cardSurface(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  title,
                  style: openSansBold.copyWith(fontSize: 16),
                ),
              ),
              for (final option in options)
                ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  title: Text(
                    option.$1,
                    style: openSansMedium.copyWith(fontSize: 14),
                  ),
                  trailing: selected == option.$2
                      ? const Icon(Icons.check_circle_rounded, color: _accent, size: 20)
                      : null,
                  onTap: () {
                    Get.back();
                    onPick(option.$2);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await AppConfirmDialog.show(
      context,
      title: 'Clear History?',
      message:
          'All saved notifications will be deleted permanently. This cannot be undone.',
      icon: Icons.delete_sweep_rounded,
      confirmLabel: 'Clear All',
      isDestructive: true,
    );
    if (ok) {
      _history?.clearHistory();
      Get.snackbar('Cleared', 'All notifications were deleted');
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;

  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: openSansBold.copyWith(
          fontSize: 11.5,
          letterSpacing: 0.8,
          color: _accent,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;

  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppUi.cardSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppUi.cardBorder(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}
