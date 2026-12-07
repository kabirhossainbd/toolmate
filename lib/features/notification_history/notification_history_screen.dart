import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/app_icon_resolver.dart';
import '../../core/app_ui.dart';
import '../../core/settings/app_settings_controller.dart';
import '../../core/style.dart';
import '../../core/widgets/app_motion.dart';
import '../../core/widgets/smooth_scroll.dart';
import '../../routes/app_routes.dart';
import 'notification_history_controller.dart';
import 'notification_model.dart';

// In-memory icon cache to avoid repeated async calls
final Map<String, Uint8List?> _iconCache = {};

Future<bool> _confirmDeleteNotification(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return AppConfirmDialog.show(
    context,
    title: title,
    message: message,
    icon: Icons.notifications_off_rounded,
    confirmLabel: 'Delete',
    isDestructive: true,
  );
}

Widget _swipeDeleteBackground() {
  return Container(
    alignment: Alignment.centerRight,
    margin: const EdgeInsets.fromLTRB(14, 0, 14, 9),
    padding: const EdgeInsets.symmetric(horizontal: 20),
    decoration: BoxDecoration(
      color: AppUi.brandCoral,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 20),
        const SizedBox(width: 6),
        Text(
          'Delete',
          style: openSansSemiBold.copyWith(color: Colors.white, fontSize: 13),
        ),
      ],
    ),
  );
}

/// Notification UI design tokens harmonized with Toolmate palette & Open_Sans.
class _NotifUi {
  static const Color accent = AppUi.brandCyan;
  static const Color unread = AppUi.brandOrange;
  static const Color bubbleLight = Colors.white;
  static const Color bubbleDark = Color(0xFF161B24);

  static Color card(BuildContext context) => AppUi.cardSurface(context);

  static Color muted(BuildContext context, [double a = 0.55]) =>
      Theme.of(context).colorScheme.onSurface.withValues(alpha: a);

  static Color border(BuildContext context, {bool unread = false}) {
    if (unread) return accent.withValues(alpha: 0.42);
    return AppUi.cardBorder(context);
  }
}

String _formatMessageShare(NotificationModel m, String appName) {
  final time = DateFormat('MMM dd, yyyy · hh:mm a').format(m.timestamp);
  return '${m.senderName} ($appName)\n$time\n\n${m.text}';
}

Future<void> _copyMessage(String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  Get.snackbar(
    'Copied',
    'Message copied to clipboard',
    snackPosition: SnackPosition.BOTTOM,
    duration: const Duration(seconds: 1),
    margin: const EdgeInsets.all(12),
    borderRadius: 12,
  );
}

Future<void> _shareMessage(NotificationModel m, String appName) async {
  await SharePlus.instance.share(
    ShareParams(
      text: _formatMessageShare(m, appName),
      subject: 'Message from ${m.senderName}',
    ),
  );
}

String notificationAppName(String packageName) {
  if (packageName.contains('facebook.orca')) return 'Messenger';
  if (packageName.contains('whatsapp')) return 'WhatsApp';
  if (packageName.contains('facebook.katana')) return 'Facebook';
  if (packageName.contains('truecaller')) return 'Truecaller';
  if (packageName.contains('android.mms')) return 'Messages';
  if (packageName.contains('microsoft.teams')) return 'Teams';
  if (packageName.contains('android.dialer')) return 'Phone';
  if (packageName.contains('linkedin')) return 'LinkedIn';
  if (packageName.contains('instagram')) return 'Instagram';
  if (packageName.contains('telegram')) return 'Telegram';
  if (packageName.contains('snapchat')) return 'Snapchat';
  if (packageName.contains('twitter') || packageName.contains('x.com')) {
    return 'X (Twitter)';
  }
  if (packageName.contains('gmail')) return 'Gmail';
  if (packageName.contains('chrome')) return 'Chrome';
  if (packageName.contains('tiktok') ||
      packageName.contains('musically') ||
      packageName.contains('aweme')) {
    return 'TikTok';
  }
  if (packageName.contains('spotify')) return 'Spotify';
  final parts = packageName.split('.');
  return parts.last.capitalizeFirst ?? packageName;
}

Color notificationAppColor(String packageName) {
  if (packageName.contains('orca')) return const Color(0xFF0084FF);
  if (packageName.contains('whatsapp')) return const Color(0xFF25D366);
  if (packageName.contains('youtube')) return const Color(0xFFFF0000);
  if (packageName.contains('teams')) return const Color(0xFF6264A7);
  if (packageName.contains('truecaller')) return const Color(0xFF0087FF);
  if (packageName.contains('mms')) return const Color(0xFF1E88E5);
  if (packageName.contains('instagram')) return const Color(0xFFE1306C);
  if (packageName.contains('telegram')) return const Color(0xFF229ED9);
  if (packageName.contains('gmail')) return const Color(0xFFEA4335);
  if (packageName.contains('spotify')) return const Color(0xFF1DB954);
  if (packageName.contains('tiktok') || packageName.contains('musically')) {
    return const Color(0xFF111111);
  }
  return AppUi.brandBlue;
}

void _showNotificationDetailSheet(
  BuildContext context, {
  required NotificationHistoryController controller,
  required NotificationModel message,
  required String appName,
  required String packageName,
  required Color appColor,
}) {
  controller.markMessageRead(message);
  final isDark = Theme.of(context).brightness == Brightness.dark;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppUi.cardSurface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  if (message.senderIcon != null)
                    _SenderIcon(
                      senderIcon: message.senderIcon!,
                      size: 44,
                      appIcon: _AppIcon(
                        packageName: packageName,
                        size: 44,
                        fallbackLabel: safeInitial(message.senderName),
                        fallbackColor: appColor,
                      ),
                    )
                  else
                    _AppIcon(
                      packageName: packageName,
                      size: 44,
                      fallbackLabel: safeInitial(message.senderName),
                      fallbackColor: appColor,
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.senderName,
                          style: openSansBold.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appName,
                          style: openSansSemiBold.copyWith(
                            fontSize: 11.5,
                            color: _NotifUi.accent,
                          ),
                        ),
                        Text(
                          DateFormat('EEE, MMM dd · hh:mm a')
                              .format(message.timestamp),
                          style: openSansRegular.copyWith(
                            fontSize: 11,
                            color: _NotifUi.muted(context, 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFF3F6FA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppUi.cardBorder(context)),
                ),
                child: SelectableText(
                  message.text,
                  style: openSansRegular.copyWith(
                    fontSize: 13.5,
                    height: 1.45,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _copyMessage(message.text);
                      },
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: Text('Copy', style: openSansSemiBold.copyWith(fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _NotifUi.accent,
                        side: BorderSide(
                            color: _NotifUi.accent.withValues(alpha: 0.4)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _shareMessage(message, appName);
                      },
                      icon: const Icon(Icons.ios_share_rounded, size: 17),
                      label: Text('Share', style: openSansBold.copyWith(fontSize: 13)),
                      style: FilledButton.styleFrom(
                        backgroundColor: _NotifUi.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

void _showCopyShareSheet(
  BuildContext context, {
  required NotificationModel message,
  required String appName,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  Get.bottomSheet(
    SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1F27) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.copy_rounded, size: 20, color: _NotifUi.accent),
              title: const Text('Copy message', style: TextStyle(fontSize: 13)),
              onTap: () {
                Get.back();
                _copyMessage(message.text);
              },
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.ios_share_rounded, size: 20, color: _NotifUi.accent),
              title: const Text('Share message', style: TextStyle(fontSize: 13)),
              onTap: () {
                Get.back();
                _shareMessage(message, appName);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class NotificationHistoryScreen extends StatefulWidget {
  const NotificationHistoryScreen({super.key});

  @override
  State<NotificationHistoryScreen> createState() => _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState extends State<NotificationHistoryScreen>
    with WidgetsBindingObserver {
  late final NotificationHistoryController controller;
  bool _showSearch = false;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = Get.isRegistered<NotificationHistoryController>()
        ? Get.find<NotificationHistoryController>()
        : Get.put(NotificationHistoryController(), permanent: true);
    // Sync BG isolate writes when opening the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.refreshFromDisk(forceReopen: true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      controller.refreshFromDisk(forceReopen: true);
      controller.refreshPermission();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    final opening = !_showSearch;
    setState(() => _showSearch = opening);
    if (!opening) {
      _searchController.clear();
      // Clear after frame so SizeTransition stays smooth.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.clearSearch();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : Colors.black87;

    return AppUi.gradientScaffold(
      context: context,
      appBar: AppBar(
        centerTitle: false,
        leadingWidth: 44,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        titleSpacing: 4,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: AppUi.accentGradient(_NotifUi.accent),
                borderRadius: BorderRadius.circular(10),
                boxShadow: AppUi.softGlow(_NotifUi.accent, opacity: 0.25),
              ),
              child: const Icon(
                Icons.notifications_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                'Notifications',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: openSansBold.copyWith(fontSize: 17, color: titleColor),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              _showSearch ? Icons.close_rounded : Icons.search_rounded,
              size: 20,
            ),
            tooltip: 'Search',
            onPressed: _toggleSearch,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.settings_outlined, size: 20),
            tooltip: 'Notification Settings',
            onPressed: () => Get.toNamed(Routes.notificationSettings),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.more_vert_rounded, size: 20),
            tooltip: 'More Options',
            onPressed: () => _showMenu(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Smooth animated access warning banner
            Obx(() {
              if (controller.permissionGranted.value) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                child: AppScaleTap(
                  onTap: controller.requestAccessAndStart,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppUi.brandOrange.withValues(alpha: 0.16)
                          : const Color(0xFFFFF4E5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppUi.brandOrange.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: AppUi.brandOrange,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.notifications_off_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Notification access is off. Tap to enable & start recording.',
                            style: openSansMedium.copyWith(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.orange.shade200
                                  : const Color(0xFF5D4037),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppUi.brandOrange,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),

            // Quick View Toggle Strip: By App | Timeline + Unread / Filter count
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
              child: _buildQuickModeStrip(context),
            ),

            // Smooth animated search field
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _showSearch
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _NotifUi.card(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppUi.cardBorder(context)),
                        ),
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          style: openSansRegular.copyWith(fontSize: 13.5),
                          onChanged: controller.updateSearch,
                          decoration: InputDecoration(
                            hintText: 'Search notifications, senders or apps...',
                            hintStyle: openSansRegular.copyWith(
                              fontSize: 12.5,
                              color: _NotifUi.muted(context, 0.48),
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 19,
                              color: _NotifUi.muted(context, 0.5),
                            ),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.close_rounded, size: 17),
                              onPressed: () {
                                _searchController.clear();
                                controller.clearSearch();
                              },
                            ),
                            filled: false,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 12,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            // Active filter pills
            Obx(() {
              final hasActive = controller.timeFilter.value != 'All' ||
                  controller.selectedApp.value != 'All' ||
                  controller.unreadOnly.value ||
                  controller.sortOrder.value != 'New First';
              if (!hasActive) return const SizedBox.shrink();
              return SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [
                    if (controller.unreadOnly.value)
                      _ActiveFilterPill(
                        label: 'Unread',
                        onClear: () => controller.toggleUnreadOnly(false),
                      ),
                    if (controller.timeFilter.value != 'All')
                      _ActiveFilterPill(
                        label: controller.timeFilter.value,
                        onClear: () => controller.updateTimeFilter('All'),
                      ),
                    if (controller.selectedApp.value != 'All')
                      _ActiveFilterPill(
                        label: notificationAppName(controller.selectedApp.value),
                        onClear: () => controller.updateAppFilter('All'),
                      ),
                    if (controller.sortOrder.value != 'New First')
                      _ActiveFilterPill(
                        label: controller.sortOrder.value,
                        onClear: () => controller.updateSortOrder('New First'),
                      ),
                    TextButton(
                      onPressed: controller.resetFilters,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Clear all',
                        style: openSansSemiBold.copyWith(
                          fontSize: 11.5,
                          color: _NotifUi.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            Expanded(child: _buildListSection(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickModeStrip(BuildContext context) {
    final settings = Get.isRegistered<AppSettingsController>()
        ? Get.find<AppSettingsController>()
        : null;
    if (settings == null) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final grouped = settings.groupNotifications.value;
      final unreadOnly = controller.unreadOnly.value;
      final totalUnread = controller.unreadByApp.values.fold<int>(0, (a, b) => a + b);
      final hasFilters = controller.timeFilter.value != 'All' ||
          controller.selectedApp.value != 'All' ||
          controller.sortOrder.value != 'New First';

      return Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _NotifUi.card(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppUi.cardBorder(context)),
              ),
              child: Row(
                children: [
                  _ModeTogglePill(
                    icon: Icons.workspaces_rounded,
                    label: 'By App',
                    selected: grouped,
                    onTap: () => settings.setGroupNotifications(true),
                  ),
                  const SizedBox(width: 4),
                  _ModeTogglePill(
                    icon: Icons.view_agenda_rounded,
                    label: 'Timeline',
                    selected: !grouped,
                    onTap: () => settings.setGroupNotifications(false),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          AppScaleTap(
            onTap: () => controller.toggleUnreadOnly(!unreadOnly),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: unreadOnly
                    ? _NotifUi.unread
                    : _NotifUi.card(context),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: unreadOnly
                      ? _NotifUi.unread
                      : AppUi.cardBorder(context),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    unreadOnly
                        ? Icons.mark_unread_chat_alt_rounded
                        : Icons.mark_unread_chat_alt_outlined,
                    size: 15,
                    color: unreadOnly
                        ? Colors.white
                        : (totalUnread > 0
                            ? _NotifUi.unread
                            : (isDark ? Colors.white70 : Colors.black54)),
                  ),
                  if (totalUnread > 0) ...[
                    const SizedBox(width: 4),
                    Text(
                      '$totalUnread',
                      style: openSansNumeric.copyWith(
                        fontSize: 11.5,
                        color: unreadOnly ? Colors.white : _NotifUi.unread,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          AppScaleTap(
            onTap: () => _showFilterBottomSheet(context),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: hasFilters
                    ? _NotifUi.accent
                    : _NotifUi.card(context),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: hasFilters
                      ? _NotifUi.accent
                      : AppUi.cardBorder(context),
                ),
              ),
              child: Icon(
                Icons.tune_rounded,
                size: 17,
                color: hasFilters
                    ? Colors.white
                    : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
          ),
        ],
      );
    });
  }

  void _showMenu(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Get.bottomSheet(
      SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.settings_outlined,
                    color: isDark ? Colors.white70 : Colors.black87),
                title: const Text('Settings'),
                onTap: () {
                  Get.back();
                  Get.toNamed(Routes.notificationSettings);
                },
              ),
              ListTile(
                leading: Icon(Icons.filter_list_rounded,
                    color: isDark ? Colors.white70 : Colors.black87),
                title: const Text('Filter'),
                onTap: () {
                  Get.back();
                  _showFilterBottomSheet(context);
                },
              ),
              ListTile(
                leading: Icon(Icons.ios_share_rounded,
                    color: isDark ? Colors.white70 : Colors.black87),
                title: const Text('Export as Text'),
                onTap: () {
                  Get.back();
                  controller.exportNotifications(format: 'text');
                },
              ),
              ListTile(
                leading: Icon(Icons.table_chart_outlined,
                    color: isDark ? Colors.white70 : Colors.black87),
                title: const Text('Export as CSV / Excel'),
                onTap: () {
                  Get.back();
                  controller.exportNotifications(format: 'csv');
                },
              ),
              ListTile(
                leading: const Icon(Icons.mark_email_read_outlined,
                    color: _NotifUi.accent),
                title: const Text('Mark all as read'),
                onTap: () async {
                  Get.back();
                  await controller.markAllRead();
                  Get.snackbar('Done', 'All notifications marked as read');
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.delete_sweep, color: Colors.redAccent),
                title: const Text('Clear All Notifications',
                    style: TextStyle(
                        color: Colors.redAccent, fontWeight: FontWeight.bold)),
                onTap: () {
                  Get.back();
                  _confirmClear();
                },
              ),
              ListTile(
                leading: Icon(Icons.close,
                    color: isDark ? Colors.white54 : Colors.black54),
                title: const Text('Cancel'),
                onTap: () => Get.back(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmClear() async {
    final ok = await AppConfirmDialog.show(
      context,
      title: 'Clear History?',
      message: 'This will delete all saved notifications permanently.',
      icon: Icons.delete_sweep_rounded,
      confirmLabel: 'Clear All',
      isDestructive: true,
    );
    if (ok) {
      controller.clearHistory();
    }
  }

  Future<void> _pickCustomRange(StateSetter setModalState) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: controller.customStart.value ??
            now.subtract(const Duration(days: 7)),
        end: controller.customEnd.value ?? now,
      ),
    );
    if (range != null) {
      controller.updateCustomRange(range.start, range.end);
      setModalState(() {});
    }
  }

  void _showFilterBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Get.bottomSheet(
      SafeArea(
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.88,
              ),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Get.back(),
                      ),
                      const Text(
                        'FILTERS',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          controller.resetFilters();
                          setModalState(() {});
                        },
                        child: const Text(
                          'RESET',
                          style: TextStyle(
                            color: Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Unread only',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            value: controller.unreadOnly.value,
                            activeThumbColor: _NotifUi.accent,
                            onChanged: (v) {
                              controller.toggleUnreadOnly(v);
                              setModalState(() {});
                            },
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'SORT BY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final label in [
                                'New First',
                                'Old First',
                                'A-Z',
                                'Z-A'
                              ])
                                _FilterChip(
                                  label: label == 'A-Z'
                                      ? 'A - Z'
                                      : label == 'Z-A'
                                          ? 'Z - A'
                                          : label,
                                  isSelected:
                                      controller.sortOrder.value == label,
                                  onTap: () {
                                    controller.updateSortOrder(label);
                                    setModalState(() {});
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'TIME',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final label in [
                                'All',
                                'Today',
                                'Yesterday',
                                'This Week',
                                'This Month',
                                'Custom',
                              ])
                                _FilterChip(
                                  label: label,
                                  isSelected:
                                      controller.timeFilter.value == label,
                                  onTap: () async {
                                    if (label == 'Custom') {
                                      await _pickCustomRange(setModalState);
                                    } else {
                                      controller.updateTimeFilter(label);
                                      setModalState(() {});
                                    }
                                  },
                                ),
                            ],
                          ),
                          if (controller.timeFilter.value == 'Custom' &&
                              controller.customStart.value != null &&
                              controller.customEnd.value != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                '${DateFormat('MMM dd, yyyy').format(controller.customStart.value!)} → ${DateFormat('MMM dd, yyyy').format(controller.customEnd.value!)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.white70
                                      : Colors.black54,
                                ),
                              ),
                            ),
                          const SizedBox(height: 24),
                          const Text(
                            'APP',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Obx(() {
                            final apps = controller.uniqueApps;
                            return Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final app in apps.take(20))
                                  _FilterChip(
                                    label: app == 'All'
                                        ? 'All Apps'
                                        : notificationAppName(app),
                                    isSelected:
                                        controller.selectedApp.value == app,
                                    onTap: () {
                                      controller.updateAppFilter(app);
                                      setModalState(() {});
                                    },
                                  ),
                              ],
                            );
                          }),
                          const SizedBox(height: 24),
                          const Text(
                            'EXPORT',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _FilterChip(
                                label: 'CSV / Excel',
                                isSelected: false,
                                onTap: () {
                                  Get.back();
                                  controller.exportNotifications(
                                      format: 'csv');
                                },
                              ),
                              _FilterChip(
                                label: 'Text File',
                                isSelected: false,
                                onTap: () {
                                  Get.back();
                                  controller.exportNotifications(
                                      format: 'text');
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _NotifUi.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      onPressed: () => Get.back(),
                      child: const Text('Apply filters',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _emptyHistory(BuildContext context) {
    final hasFilters = controller.searchQuery.value.isNotEmpty ||
        controller.unreadOnly.value ||
        controller.timeFilter.value != 'All' ||
        controller.selectedApp.value != 'All';

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: _NotifUi.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasFilters
                    ? Icons.filter_alt_off_rounded
                    : Icons.notifications_none_rounded,
                size: 38,
                color: _NotifUi.accent,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              hasFilters
                  ? 'No matching notifications'
                  : (controller.permissionGranted.value
                      ? 'Waiting for notifications'
                      : 'Notification access is off'),
              style: openSansBold.copyWith(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasFilters
                  ? 'Try clearing search or active filters to see all saved history.'
                  : (controller.permissionGranted.value
                      ? 'Incoming alerts from WhatsApp, Messenger & other apps will appear here automatically.'
                      : 'Enable notification access above to start capturing alerts safely offline.'),
              textAlign: TextAlign.center,
              style: openSansRegular.copyWith(
                fontSize: 13,
                height: 1.4,
                color: _NotifUi.muted(context, 0.6),
              ),
            ),
            const SizedBox(height: 16),
            if (hasFilters)
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  controller.resetFilters();
                  controller.clearSearch();
                },
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Reset Filters'),
              )
            else if (!controller.permissionGranted.value)
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _NotifUi.accent),
                onPressed: controller.requestAccessAndStart,
                icon: const Icon(Icons.notifications_active_rounded, size: 17),
                label: const Text('Enable Access'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildListSection(BuildContext context) {
    return Obx(() {
      controller.readStateVersion.value;
      final grouped = Get.isRegistered<AppSettingsController>()
          ? Get.find<AppSettingsController>().groupNotifications.value
          : true;

      if (grouped) {
        if (controller.groupedNotifications.isEmpty) {
          return _emptyHistory(context);
        }
        return _buildGroupedAppList(context);
      }

      if (controller.filteredNotifications.isEmpty) {
        return _emptyHistory(context);
      }
      return _buildFlatNotificationList(context);
    });
  }

  Widget _buildFlatNotificationList(BuildContext context) {
    final items = controller.filteredNotifications;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView.builder(
      physics: SmoothScroll.physics,
      addAutomaticKeepAlives: false,
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 20),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final n = items[index];
        final appName = notificationAppName(n.packageName);
        final appColor = notificationAppColor(n.packageName);
        final preview = n.text.trim().isNotEmpty ? n.text.trim() : n.title;
        final unread = !n.isRead;

        return Dismissible(
          key: ValueKey('flat_${n.id}_${n.key}'),
          direction: DismissDirection.endToStart,
          background: _swipeDeleteBackground(),
          confirmDismiss: (_) => _confirmDeleteNotification(
            context,
            title: 'Delete notification?',
            message: 'Remove this saved notification?',
          ),
          onDismissed: (_) => controller.deleteNotification(n.id),
          child: AppScaleTap(
            onTap: () => _showNotificationDetailSheet(
              context,
              controller: controller,
              message: n,
              appName: appName,
              packageName: n.packageName,
              appColor: appColor,
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Material(
                color: unread
                    ? (isDark
                        ? _NotifUi.accent.withValues(alpha: 0.12)
                        : _NotifUi.accent.withValues(alpha: 0.06))
                    : _NotifUi.card(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: _NotifUi.border(context, unread: unread),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _showNotificationDetailSheet(
                  context,
                  controller: controller,
                  message: n,
                  appName: appName,
                  packageName: n.packageName,
                  appColor: appColor,
                ),
                onLongPress: () => _showCopyShareSheet(
                  context,
                  message: n,
                  appName: appName,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      _AppIcon(
                        packageName: n.packageName,
                        size: 46,
                        fallbackLabel: safeInitial(appName),
                        fallbackColor: appColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (unread)
                                  Container(
                                    width: 7,
                                    height: 7,
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: const BoxDecoration(
                                      color: _NotifUi.unread,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                Expanded(
                                  child: Text(
                                    n.senderName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: (unread
                                            ? openSansBold
                                            : openSansSemiBold)
                                        .copyWith(
                                      fontSize: 14.5,
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  DateFormat('hh:mm a').format(n.timestamp),
                                  style: openSansNumeric.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: unread
                                        ? _NotifUi.accent
                                        : _NotifUi.muted(context, 0.55),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              appName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: openSansSemiBold.copyWith(
                                fontSize: 11,
                                color: appColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              preview,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: openSansRegular.copyWith(
                                fontSize: 12.5,
                                height: 1.32,
                                color: _NotifUi.muted(
                                  context,
                                  unread ? 0.82 : 0.62,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGroupedAppList(BuildContext context) {
    final appKeys = controller.groupedNotifications.keys.toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView.builder(
      physics: SmoothScroll.physics,
      addAutomaticKeepAlives: false,
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 20),
      itemCount: appKeys.length,
      itemBuilder: (context, index) {
        final packageName = appKeys[index];
        final appNotifs = controller.groupedNotifications[packageName]!;
        final latestNotif = appNotifs.first;
        final unreadCount = controller.unreadCountForApp(packageName);
        final totalCount = appNotifs.length;
        final badgeCount = unreadCount > 0 ? unreadCount : totalCount;
        final hasUnread = unreadCount > 0;
        final preview = latestNotif.text.trim().isNotEmpty
            ? latestNotif.text.trim()
            : latestNotif.title;
        final appName = notificationAppName(packageName);
        final appColor = notificationAppColor(packageName);

        return Dismissible(
          key: ValueKey('app_$packageName'),
          direction: DismissDirection.endToStart,
          background: _swipeDeleteBackground(),
          confirmDismiss: (_) => _confirmDeleteNotification(
            context,
            title: 'Delete notifications?',
            message:
                'Remove all saved notifications from $appName? This cannot be undone.',
          ),
          onDismissed: (_) => controller.deleteByPackage(packageName),
          child: AppScaleTap(
            onTap: () {
              Get.toNamed(
                Routes.notificationApp,
                arguments: {
                  'packageName': packageName,
                  'appName': appName,
                  'appColor': appColor,
                },
              );
            },
            child: Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Material(
                color: _NotifUi.card(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: _NotifUi.border(context, unread: hasUnread),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Get.toNamed(
                    Routes.notificationApp,
                    arguments: {
                      'packageName': packageName,
                      'appName': appName,
                      'appColor': appColor,
                    },
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _AppIcon(
                            packageName: packageName,
                            size: 46,
                            fallbackLabel: safeInitial(appName),
                            fallbackColor: appColor,
                          ),
                          Positioned(
                            right: -3,
                            bottom: -3,
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 20,
                                minHeight: 20,
                              ),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              decoration: BoxDecoration(
                                color: hasUnread
                                    ? _NotifUi.unread
                                    : _NotifUi.accent,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _NotifUi.card(context),
                                  width: 1.8,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  badgeCount > 99 ? '99+' : '$badgeCount',
                                  style: openSansNumeric.copyWith(
                                    color: Colors.white,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    appName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: openSansBold.copyWith(
                                      fontSize: 15,
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  DateFormat('hh:mm a')
                                      .format(latestNotif.timestamp),
                                  style: openSansNumeric.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: hasUnread
                                        ? _NotifUi.unread
                                        : _NotifUi.muted(context, 0.55),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${latestNotif.senderName}: $preview',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: openSansRegular.copyWith(
                                fontSize: 12.5,
                                height: 1.32,
                                fontWeight: hasUnread
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                                color: _NotifUi.muted(
                                  context,
                                  hasUnread ? 0.84 : 0.62,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 19,
                        color: _NotifUi.muted(context, 0.35),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ),
          ),
        );
      },
    );
  }
}

class _ModeTogglePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTogglePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: AppScaleTap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? _NotifUi.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected
                    ? Colors.white
                    : (isDark ? Colors.white70 : Colors.black87),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: openSansSemiBold.copyWith(
                    fontSize: 11.5,
                    color: selected
                        ? Colors.white
                        : (isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveFilterPill extends StatelessWidget {
  final String label;
  final VoidCallback onClear;

  const _ActiveFilterPill({required this.label, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6, top: 2, bottom: 2),
      child: InputChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        onDeleted: onClear,
        deleteIconColor: _NotifUi.accent,
        backgroundColor: _NotifUi.accent.withValues(alpha: 0.12),
        side: BorderSide.none,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unselectedText = isDark ? Colors.white70 : Colors.black87;

    return AppScaleTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? _NotifUi.accent
              : Colors.grey.withValues(alpha: isDark ? 0.2 : 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: openSansSemiBold.copyWith(
            color: isSelected ? Colors.white : unselectedText,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class AppNotificationsScreen extends StatefulWidget {
  final String packageName;
  final String appName;
  final Color appColor;

  const AppNotificationsScreen({
    super.key,
    required this.packageName,
    required this.appName,
    required this.appColor,
  });

  @override
  State<AppNotificationsScreen> createState() => _AppNotificationsScreenState();
}

class _AppNotificationsScreenState extends State<AppNotificationsScreen> {
  late final NotificationHistoryController controller;
  final _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<NotificationHistoryController>()
        ? Get.find<NotificationHistoryController>()
        : Get.put(NotificationHistoryController());
  }

  @override
  void dispose() {
    // Don't leave parent search sticky when leaving this screen.
    if (controller.searchQuery.value.isNotEmpty) {
      controller.clearSearch();
    }
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    final opening = !_showSearch;
    setState(() => _showSearch = opening);
    if (!opening) {
      _searchController.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.clearSearch();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : Colors.black87;

    return AppUi.gradientScaffold(
      context: context,
      appBar: AppBar(
        centerTitle: false,
        leadingWidth: 44,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          tooltip: 'Back',
          onPressed: () {
            if (controller.searchQuery.value.isNotEmpty) {
              controller.clearSearch();
            }
            Get.back();
          },
        ),
        titleSpacing: 4,
        title: Obx(() {
          controller.readStateVersion.value;
          controller.notifications.length;
          final total = controller.notificationsForApp(widget.packageName).length;
          return Row(
            children: [
              _AppIcon(
                packageName: widget.packageName,
                size: 34,
                fallbackLabel: safeInitial(widget.appName),
                fallbackColor: widget.appColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: openSansBold.copyWith(
                        fontSize: 16,
                        color: titleColor,
                      ),
                    ),
                    Text(
                      '$total notifications',
                      style: openSansNumeric.copyWith(
                        color: _NotifUi.muted(context, 0.55),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
        actions: [
          IconButton(
            icon: Icon(
              _showSearch ? Icons.close_rounded : Icons.search_rounded,
              size: 20,
            ),
            tooltip: 'Search',
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _showSearch
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _NotifUi.card(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppUi.cardBorder(context)),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: controller.updateSearch,
                          autofocus: true,
                          style: openSansRegular.copyWith(fontSize: 13.5),
                          decoration: InputDecoration(
                            hintText: 'Search ${widget.appName}...',
                            hintStyle: openSansRegular.copyWith(
                              fontSize: 12.5,
                              color: _NotifUi.muted(context, 0.48),
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 19,
                              color: _NotifUi.muted(context, 0.5),
                            ),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.close_rounded, size: 17),
                              onPressed: () {
                                _searchController.clear();
                                controller.clearSearch();
                              },
                            ),
                            filled: false,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 12,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: Obx(() {
                controller.readStateVersion.value;
                controller.searchQuery.value;
                controller.timeFilter.value;
                controller.unreadOnly.value;
                final items =
                    controller.notificationsForApp(widget.packageName);

                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      'No messages found',
                      style: openSansMedium.copyWith(
                        fontSize: 13.5,
                        color: _NotifUi.muted(context, 0.55),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  physics: SmoothScroll.physics,
                  addAutomaticKeepAlives: false,
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final n = items[index];
                    final unread = !n.isRead;
                    final when = DateFormat('dd MMM · hh:mm a')
                        .format(n.timestamp);
                    return Dismissible(
                      key: ValueKey('notif_${n.id}_${n.key}'),
                      direction: DismissDirection.endToStart,
                      background: _swipeDeleteBackground(),
                      confirmDismiss: (_) => _confirmDeleteNotification(
                        context,
                        title: 'Delete notification?',
                        message: 'Remove this saved notification?',
                      ),
                      onDismissed: (_) => controller.deleteNotification(n.id),
                      child: AppScaleTap(
                        onTap: () => _showNotificationDetailSheet(
                          context,
                          controller: controller,
                          message: n,
                          appName: widget.appName,
                          packageName: widget.packageName,
                          appColor: widget.appColor,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: Material(
                            color: unread
                                ? (isDark
                                    ? _NotifUi.accent.withValues(alpha: 0.12)
                                    : _NotifUi.accent.withValues(alpha: 0.06))
                                : _NotifUi.card(context),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: BorderSide(
                                color: _NotifUi.border(context, unread: unread),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _showNotificationDetailSheet(
                              context,
                              controller: controller,
                              message: n,
                              appName: widget.appName,
                              packageName: widget.packageName,
                              appColor: widget.appColor,
                            ),
                            onLongPress: () => _showCopyShareSheet(
                              context,
                              message: n,
                              appName: widget.appName,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SenderIconOrFallback(
                                    message: n,
                                    packageName: widget.packageName,
                                    appName: widget.appName,
                                    appColor: widget.appColor,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                n.senderName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: (unread
                                                        ? openSansBold
                                                        : openSansSemiBold)
                                                    .copyWith(
                                                  fontSize: 14.5,
                                                  color: isDark
                                                      ? Colors.white
                                                      : Colors.black87,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              when,
                                              style: openSansNumeric.copyWith(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                                color: _NotifUi.muted(
                                                    context, 0.5),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          n.text,
                                          style: openSansRegular.copyWith(
                                            fontSize: 13,
                                            height: 1.38,
                                            color: isDark
                                                ? Colors.white70
                                                : Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _SenderIconOrFallback extends StatelessWidget {
  final NotificationModel message;
  final String packageName;
  final String appName;
  final Color appColor;

  const _SenderIconOrFallback({
    required this.message,
    required this.packageName,
    required this.appName,
    required this.appColor,
  });

  @override
  Widget build(BuildContext context) {
    final appIcon = _AppIcon(
      packageName: packageName,
      size: 40,
      fallbackLabel: safeInitial(appName),
      fallbackColor: appColor,
    );
    if (message.senderIcon != null && message.senderIcon!.isNotEmpty) {
      return _SenderIcon(
        senderIcon: message.senderIcon!,
        size: 40,
        appIcon: appIcon,
      );
    }
    return appIcon;
  }
}

/// Widget that loads the real launcher icon for a given package, with gradient fallback.
class _AppIcon extends StatefulWidget {
  final String packageName;
  final double size;
  final String fallbackLabel;
  final Color fallbackColor;

  const _AppIcon({
    required this.packageName,
    required this.size,
    required this.fallbackLabel,
    required this.fallbackColor,
  });

  @override
  State<_AppIcon> createState() => _AppIconState();
}

class _AppIconState extends State<_AppIcon> {
  Future<Uint8List?>? _iconFuture;

  @override
  void initState() {
    super.initState();
    if (!_iconCache.containsKey(widget.packageName)) {
      _iconFuture = _resolveIcon();
    }
  }

  @override
  void didUpdateWidget(covariant _AppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.packageName != widget.packageName &&
        !_iconCache.containsKey(widget.packageName)) {
      _iconFuture = _resolveIcon();
    }
  }

  Future<Uint8List?> _resolveIcon() async {
    if (_iconCache.containsKey(widget.packageName)) {
      return _iconCache[widget.packageName];
    }
    try {
      final icon = await AppIconResolver.getIcon(widget.packageName);
      _iconCache[widget.packageName] = icon;
      return icon;
    } catch (_) {
      _iconCache[widget.packageName] = null;
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final fallbackColor = widget.fallbackColor;

    // Hot path: cache hit — no FutureBuilder.
    if (_iconCache.containsKey(widget.packageName)) {
      final cached = _iconCache[widget.packageName];
      if (cached != null) {
        return _IconCircle(size: size, bytes: cached);
      }
      return _FallbackIcon(
        size: size,
        label: widget.fallbackLabel,
        color: fallbackColor,
      );
    }

    return FutureBuilder<Uint8List?>(
      future: _iconFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.data != null) {
          return _IconCircle(size: size, bytes: snapshot.data!);
        }
        return _FallbackIcon(
          size: size,
          label: widget.fallbackLabel,
          color: fallbackColor,
        );
      },
    );
  }
}

class _IconCircle extends StatelessWidget {
  final double size;
  final Uint8List bytes;

  const _IconCircle({required this.size, required this.bytes});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipOval(
        child: Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.low,
          cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
          cacheHeight: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        ),
      ),
    );
  }
}

class _FallbackIcon extends StatelessWidget {
  final double size;
  final String label;
  final Color color;

  const _FallbackIcon({
    required this.size,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.45,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

/// Widget that shows the sender's profile photo (from notification largeIcon/senderIcon).
/// Falls back to the given [appIcon] widget if the image fails to render.
class _SenderIcon extends StatelessWidget {
  final Uint8List senderIcon;
  final double size;
  final Widget appIcon;

  const _SenderIcon({
    required this.senderIcon,
    required this.size,
    required this.appIcon,
  });

  @override
  Widget build(BuildContext context) {
    try {
      return ClipOval(
        child: Image.memory(
          senderIcon,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.low,
          cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
          cacheHeight: (size * MediaQuery.devicePixelRatioOf(context)).round(),
          errorBuilder: (context, error, stack) => appIcon,
        ),
      );
    } catch (_) {
      return appIcon;
    }
  }
}

/// Conversation for one sender — message-by-message with avatar, name, time, text.
class SenderConversationScreen extends StatefulWidget {
  final String packageName;
  final String appName;
  final String senderName;
  final Color appColor;

  const SenderConversationScreen({
    super.key,
    required this.packageName,
    required this.appName,
    required this.senderName,
    required this.appColor,
  });

  @override
  State<SenderConversationScreen> createState() =>
      _SenderConversationScreenState();
}

class _SenderConversationScreenState extends State<SenderConversationScreen> {
  late final NotificationHistoryController controller;
  final _scrollController = ScrollController();
  bool _didInitialScroll = false;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<NotificationHistoryController>()
        ? Get.find<NotificationHistoryController>()
        : Get.put(NotificationHistoryController());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.markConversationRead(widget.packageName, widget.senderName);
      _scrollToBottomOnce();
    });
  }

  void _scrollToBottomOnce() {
    if (_didInitialScroll) return;
    if (!_scrollController.hasClients) return;
    _didInitialScroll = true;
    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppUi.gradientScaffold(
      context: context,
      appBar: AppBar(
        centerTitle: false,
        leadingWidth: 44,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          tooltip: 'Back to ${widget.appName}',
          onPressed: () => Get.back(),
        ),
        titleSpacing: 4,
        title: Row(
          children: [
            Obx(() {
              controller.readStateVersion.value;
              final msgs = controller.conversationMessages(
                widget.packageName,
                widget.senderName,
              );
              final icon = msgs.isNotEmpty ? msgs.last.senderIcon : null;
              if (icon != null) {
                return _SenderIcon(
                  senderIcon: icon,
                  size: 36,
                  appIcon: _AppIcon(
                    packageName: widget.packageName,
                    size: 36,
                    fallbackLabel: safeInitial(widget.senderName),
                    fallbackColor: widget.appColor,
                  ),
                );
              }
              return _AppIcon(
                packageName: widget.packageName,
                size: 36,
                fallbackLabel: safeInitial(widget.senderName),
                fallbackColor: widget.appColor,
              );
            }),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.senderName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: openSansBold.copyWith(fontSize: 15),
                  ),
                  Obx(() {
                    controller.readStateVersion.value;
                    final count = controller
                        .conversationMessages(
                            widget.packageName, widget.senderName)
                        .length;
                    return Text(
                      '${widget.appName} · $count',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: openSansMedium.copyWith(
                        fontSize: 11,
                        color: _NotifUi.muted(context, 0.55),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Obx(() {
        controller.notifications.length;
        controller.readStateVersion.value;
        final sortedMessages = controller.conversationMessages(
          widget.packageName,
          widget.senderName,
        );

        if (sortedMessages.isEmpty) {
          return Center(
            child: Text(
              'No messages yet',
              style: openSansMedium.copyWith(
                fontSize: 13.5,
                color: _NotifUi.muted(context, 0.55),
              ),
            ),
          );
        }

        // Flatten date headers + messages so ListView can virtualize every row.
        final rows = <Object>[];
        String? lastDate;
        for (final m in sortedMessages) {
          final dateStr = DateFormat('EEE, MMM dd').format(m.timestamp);
          if (dateStr != lastDate) {
            rows.add(dateStr);
            lastDate = dateStr;
          }
          rows.add(m);
        }

        return ListView.builder(
          controller: _scrollController,
          physics: SmoothScroll.physics,
          addAutomaticKeepAlives: false,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
          itemCount: rows.length,
          itemBuilder: (context, index) {
            final row = rows[index];
            if (row is String) {
              return Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: _NotifUi.card(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppUi.cardBorder(context)),
                  ),
                  child: Text(
                    row,
                    style: openSansSemiBold.copyWith(
                      fontSize: 10.5,
                      color: _NotifUi.muted(context, 0.58),
                    ),
                  ),
                ),
              );
            }

            final m = row as NotificationModel;
            return Dismissible(
              key: ValueKey('msg_${m.id}'),
              direction: DismissDirection.endToStart,
              background: _swipeDeleteBackground(),
              confirmDismiss: (_) => _confirmDeleteNotification(
                context,
                title: 'Delete message?',
                message:
                    'Remove this saved notification permanently? This cannot be undone.',
              ),
              onDismissed: (_) => controller.deleteNotification(m.id),
              child: _ChatBubble(
                message: m,
                appColor: widget.appColor,
                appName: widget.appName,
                packageName: widget.packageName,
                onTap: () => _openMessageDetail(context, m),
                onLongPress: () => _showCopyShareSheet(
                  context,
                  message: m,
                  appName: widget.appName,
                ),
              ),
            );
          },
        );
      }),
    );
  }

  void _openMessageDetail(BuildContext context, NotificationModel message) {
    _showNotificationDetailSheet(
      context,
      controller: controller,
      message: message,
      appName: widget.appName,
      packageName: widget.packageName,
      appColor: widget.appColor,
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final NotificationModel message;
  final Color appColor;
  final String appName;
  final String packageName;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ChatBubble({
    required this.message,
    required this.appColor,
    required this.appName,
    required this.packageName,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unread = !message.isRead;

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
            decoration: BoxDecoration(
              color: unread
                  ? (isDark
                      ? _NotifUi.accent.withValues(alpha: 0.14)
                      : _NotifUi.accent.withValues(alpha: 0.07))
                  : (isDark ? _NotifUi.bubbleDark : _NotifUi.bubbleLight),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _NotifUi.border(context, unread: unread),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: appColor.withValues(alpha: 0.16),
                  child: Text(
                    safeInitial(message.senderName),
                    style: openSansBold.copyWith(
                      fontSize: 13,
                      color: appColor,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              message.senderName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (unread ? openSansBold : openSansSemiBold)
                                  .copyWith(fontSize: 13),
                            ),
                          ),
                          if (message.count > 1) ...[
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: appColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '×${message.count}',
                                style: openSansNumeric.copyWith(
                                  fontSize: 10.5,
                                  color: appColor,
                                ),
                              ),
                            ),
                          ],
                          Text(
                            DateFormat('hh:mm a').format(message.timestamp),
                            style: openSansNumeric.copyWith(
                              fontSize: 10.5,
                              fontWeight: unread
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: unread
                                  ? _NotifUi.accent
                                  : _NotifUi.muted(context, 0.45),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message.text,
                        style: openSansRegular.copyWith(
                          fontSize: 13,
                          height: 1.38,
                          fontWeight:
                              unread ? FontWeight.w500 : FontWeight.w400,
                          color: _NotifUi.muted(context, unread ? 0.9 : 0.72),
                        ),
                      ),
                      if (message.count > 1) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Same notification · ${message.count} times',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _NotifUi.muted(context, 0.45),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (unread)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: _NotifUi.unread,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'NEW',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          else
                            Text(
                              appName,
                              style: TextStyle(
                                fontSize: 9.5,
                                color: _NotifUi.muted(context, 0.38),
                              ),
                            ),
                          const Spacer(),
                          _MiniAction(
                            icon: Icons.copy_rounded,
                            tooltip: 'Copy',
                            onTap: () => _copyMessage(message.text),
                          ),
                          const SizedBox(width: 2),
                          _MiniAction(
                            icon: Icons.ios_share_rounded,
                            tooltip: 'Share',
                            onTap: () => _shareMessage(message, appName),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MiniAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 15, color: _NotifUi.accent),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      visualDensity: VisualDensity.compact,
      splashRadius: 16,
    );
  }
}

