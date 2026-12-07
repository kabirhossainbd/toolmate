import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:remixicon/remixicon.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/app_ui.dart';
import '../../core/settings/app_settings_controller.dart';
import '../../core/style.dart';
import '../../core/widgets/app_motion.dart';
import '../../routes/app_routes.dart';
import '../video_downloader/video_downloader_controller.dart';
import 'user_profile_controller.dart';

class UserProfileScreen extends StatelessWidget {
  final bool showBackButton;

  const UserProfileScreen({super.key, this.showBackButton = true});

  void _ensureController() {
    if (!Get.isRegistered<UserProfileController>()) {
      Get.put(UserProfileController());
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensureController();
    final controller = Get.find<UserProfileController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Obx(() {
        final profile = controller.profile.value;
        final imgFile = controller.profileImageFile;

        return CustomScrollView(
          slivers: [
            // --- Settings Header SliverAppBar ---
            SliverAppBar(
              expandedHeight: 180,
              pinned: true,
              stretch: true,
              backgroundColor: AppUi.brandDeep,
              automaticallyImplyLeading: showBackButton,
              leading: showBackButton
                  ? IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => Get.back(),
                    )
                  : null,
              title: Text(
                'Settings',
                style: openSansBold.copyWith(
                  color: Colors.white,
                  fontSize: 20,
                ),
              ),
              centerTitle: true,
              actions: [
                Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'v1.0.0',
                    style: openSansBold.copyWith(color: Colors.white, fontSize: 11),
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        gradient: AppUi.brandHero,
                      ),
                    ),
                    Positioned(
                      bottom: 20,
                      left: 20,
                      right: 20,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.settings_rounded, color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'App & Toolmate Settings',
                                style: openSansBold.copyWith(color: Colors.white, fontSize: 17),
                              ),
                              Text(
                                'Preferences, Downloads & Profile',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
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

            // --- Body Content ---
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 70),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. My Profile Option Tile Card
                    const _SectionLabel(label: 'My Profile'),
                    const SizedBox(height: 10),
                    _buildMyProfileTileCard(context, controller, profile, imgFile, isDark)
                        .animate()
                        .fade(duration: 240.ms, delay: 40.ms)
                        .slideY(begin: 0.08, end: 0, duration: 240.ms, delay: 40.ms),

                    const SizedBox(height: 24),

                    // 2. Download Settings
                    const _SectionLabel(label: 'Download Settings'),
                    const SizedBox(height: 10),
                    const _DownloaderSettingsCard()
                        .animate()
                        .fade(duration: 240.ms, delay: 80.ms)
                        .slideY(begin: 0.08, end: 0, duration: 240.ms, delay: 80.ms),

                    const SizedBox(height: 24),

                    // 3. Appearance & Language Section
                    _SectionLabel(label: 'appearance'.tr),
                    const SizedBox(height: 10),
                    const _ThemePickerCard()
                        .animate()
                        .fade(duration: 240.ms, delay: 120.ms)
                        .slideY(begin: 0.08, end: 0, duration: 240.ms, delay: 120.ms),
                    const SizedBox(height: 12),
                    const _LanguagePickerCard()
                        .animate()
                        .fade(duration: 240.ms, delay: 150.ms)
                        .slideY(begin: 0.08, end: 0, duration: 240.ms, delay: 150.ms),

                    const SizedBox(height: 24),

                    // 4. App Support & Info Section
                    const _SectionLabel(label: 'Support & Info'),
                    const SizedBox(height: 10),
                    const _AppInfoAndSupportCard()
                        .animate()
                        .fade(duration: 240.ms, delay: 180.ms)
                        .slideY(begin: 0.08, end: 0, duration: 240.ms, delay: 180.ms),

                    const SizedBox(height: 24),

                    // 5. Share App Button
                    const _ShareAppButton()
                        .animate()
                        .fade(duration: 240.ms, delay: 200.ms)
                        .slideY(begin: 0.08, end: 0, duration: 240.ms, delay: 200.ms),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildMyProfileTileCard(
    BuildContext context,
    UserProfileController controller,
    dynamic profile,
    dynamic imgFile,
    bool isDark,
  ) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          leading: GestureDetector(
            onTap: controller.showImageSourceBottomSheet,
            child: CircleAvatar(
              radius: 26,
              backgroundColor: AppUi.brandDeep,
              backgroundImage: imgFile != null ? FileImage(imgFile) : null,
              child: imgFile == null
                  ? Text(
                      profile.name.isNotEmpty ? profile.name[0].toUpperCase() : 'U',
                      style: openSansExtraBold.copyWith(
                        fontSize: 22,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
          ),
          title: Text(
            profile.name.isEmpty ? 'Your Name' : profile.name,
            style: openSansBold.copyWith(
              fontSize: 16,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          subtitle: Text(
            profile.bio.isEmpty ? 'Tap to manage profile & bio' : profile.bio,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppUi.brandDeep.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Edit',
                  style: openSansBold.copyWith(color: AppUi.brandDeep, fontSize: 12),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.edit_rounded, size: 14, color: AppUi.brandDeep),
              ],
            ),
          ),
          onTap: () {
            _showEditProfileDialog(context, controller, profile);
          },
        ),
      ),
    );
  }

  void _showEditProfileDialog(
    BuildContext context,
    UserProfileController controller,
    dynamic profile,
  ) {
    final nameTextController = TextEditingController(text: profile.name);
    final bioTextController = TextEditingController(text: profile.bio);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Get.dialog(
      AppAnimatedDialogShell(
        accentColor: AppUi.brandDeep,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    gradient: AppUi.accentGradient(AppUi.brandDeep),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Edit Profile',
                  style: openSansBold.copyWith(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameTextController,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                labelText: 'Full Name',
                hintText: 'Enter your name',
                filled: true,
                fillColor: isDark
                    ? Colors.white.withValues(alpha: 0.07)
                    : Colors.grey.withValues(alpha: 0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bioTextController,
              maxLines: 2,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                labelText: 'Bio',
                hintText: 'Write something about yourself',
                filled: true,
                fillColor: isDark
                    ? Colors.white.withValues(alpha: 0.07)
                    : Colors.grey.withValues(alpha: 0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      await controller.updateName(nameTextController.text);
                      await controller.updateBio(bioTextController.text);
                      Get.back();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppUi.brandDeep,
                    ),
                    child: const Text('Save Profile'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ────────────────────────────────────────────────
// Sub-Widgets
// ────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: AppUi.brandDeep,
      ),
    );
  }
}

class _ThemePickerCard extends StatelessWidget {
  const _ThemePickerCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = Get.find<AppSettingsController>();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161B24) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppUi.brandDeep.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.palette_rounded,
                  color: AppUi.brandDeep,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'theme'.tr,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Obx(() {
            final mode = settings.themeMode.value;
            return Row(
              children: [
                Expanded(
                  child: _SegmentChip(
                    label: 'theme_system'.tr,
                    icon: Icons.brightness_auto_rounded,
                    selected: mode == ThemeMode.system,
                    onTap: () => settings.setThemeMode(ThemeMode.system),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SegmentChip(
                    label: 'theme_light'.tr,
                    icon: Icons.light_mode_rounded,
                    selected: mode == ThemeMode.light,
                    onTap: () => settings.setThemeMode(ThemeMode.light),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SegmentChip(
                    label: 'theme_dark'.tr,
                    icon: Icons.dark_mode_rounded,
                    selected: mode == ThemeMode.dark,
                    onTap: () => settings.setThemeMode(ThemeMode.dark),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _LanguagePickerCard extends StatelessWidget {
  const _LanguagePickerCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = Get.find<AppSettingsController>();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161B24) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppUi.brandBlue.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.language_rounded,
                  color: AppUi.brandBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'language'.tr,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Obx(() {
            final code = settings.localeCode.value;
            return Row(
              children: [
                Expanded(
                  child: _SegmentChip(
                    label: 'language_en'.tr,
                    icon: Icons.translate_rounded,
                    selected: code == 'en',
                    onTap: () => settings.setLocaleCode('en'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SegmentChip(
                    label: 'language_bn'.tr,
                    icon: Icons.translate_rounded,
                    selected: code == 'bn',
                    onTap: () => settings.setLocaleCode('bn'),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _SegmentChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppUi.brandDeep;

    return Material(
      color: selected
          ? accent.withValues(alpha: isDark ? 0.35 : 0.12)
          : (isDark ? Colors.white10 : const Color(0xFFF2F4F8)),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? accent
                    : (isDark ? Colors.white70 : Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? (isDark ? Colors.white : accent)
                      : (isDark ? Colors.white70 : Colors.black54),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DownloaderSettingsCard extends StatelessWidget {
  const _DownloaderSettingsCard();

  void _ensureDownloaderController() {
    if (!Get.isRegistered<VideoDownloaderController>()) {
      Get.put(VideoDownloaderController(), permanent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensureDownloaderController();
    final controller = Get.find<VideoDownloaderController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final dividerColor = isDark ? Colors.white10 : Colors.grey.shade200;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161B24) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.grey.shade200,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          children: [
            Obx(() {
              final fmt = controller.defaultFormat.value;
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const _SettingsIconBadge(
                      icon: Remix.file_download_fill,
                      color: AppUi.brandDeep,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Default Format',
                            style: openSansSemiBold.copyWith(
                              fontSize: 14,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            fmt == 'audio'
                                ? 'Audio (${controller.defaultAudioType.value.toUpperCase()})'
                                : 'Video (MP4)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFFF1F4F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _MiniFormatPill(
                            label: 'MP4',
                            selected: fmt == 'video',
                            isDark: isDark,
                            onTap: () => controller.setDefaultFormat('video'),
                          ),
                          _MiniFormatPill(
                            label: 'MP3',
                            selected: fmt == 'audio',
                            isDark: isDark,
                            onTap: () => controller.setDefaultFormat('audio'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            Obx(() {
              final quality = controller.defaultQuality.value;
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const _SettingsIconBadge(
                      icon: Remix.hd_fill,
                      color: AppUi.brandDeep,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Default Video Quality',
                            style: openSansSemiBold.copyWith(
                              fontSize: 14,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Preferred resolution: $quality',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _SettingsDropdownPill<String>(
                      value: quality,
                      isDark: isDark,
                      items: VideoDownloaderController.qualityOptions
                          .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) controller.setDefaultQuality(val);
                      },
                    ),
                  ],
                ),
              );
            }),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            Obx(() {
              final audioQual = controller.defaultAudioQuality.value;
              final audioType = controller.defaultAudioType.value;
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const _SettingsIconBadge(
                          icon: Remix.headphone_fill,
                          color: AppUi.brandDeep,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Audio Quality & Type',
                                style: openSansSemiBold.copyWith(
                                  fontSize: 14,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${audioType.toUpperCase()} • $audioQual',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.only(left: 48),
                      child: Row(
                        children: [
                          Expanded(
                            child: _SettingsDropdownPill<String>(
                              value: audioType,
                              isDark: isDark,
                              isExpanded: true,
                              items: VideoDownloaderController.audioTypeOptions
                                  .map(
                                    (t) => DropdownMenuItem(
                                      value: t,
                                      child: Text(t.toUpperCase()),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  controller.setDefaultAudioType(val);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SettingsDropdownPill<String>(
                              value: audioQual,
                              isDark: isDark,
                              isExpanded: true,
                              items: VideoDownloaderController.audioQualityOptions
                                  .map(
                                    (q) => DropdownMenuItem(
                                      value: q,
                                      child: Text(q),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  controller.setDefaultAudioQuality(val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            Obx(() => SwitchListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  value: controller.isNotificationsEnabled.value,
                  onChanged: controller.setNotificationsEnabled,
                  title: Text(
                    'Download Notifications',
                    style: openSansSemiBold.copyWith(
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: const Text(
                    'Get notified about downloads & updates',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  secondary: const _SettingsIconBadge(
                    icon: Remix.notification_2_fill,
                    color: AppUi.brandDeep,
                  ),
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppUi.brandDeep,
                )),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            Obx(() => SwitchListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  value: controller.isAutoDownloadEnabled.value,
                  onChanged: controller.setAutoDownloadEnabled,
                  title: Text(
                    'Auto Download',
                    style: openSansSemiBold.copyWith(
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: const Text(
                    'Start download automatically on link paste',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  secondary: const _SettingsIconBadge(
                    icon: Remix.download_cloud_2_fill,
                    color: AppUi.brandDeep,
                  ),
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppUi.brandDeep,
                )),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            Obx(() {
              final toGallery = controller.saveToGallery.value;
              return SwitchListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                value: toGallery,
                onChanged: controller.setSaveToGallery,
                title: Text(
                  'Save to Photos Gallery',
                  style: openSansSemiBold.copyWith(
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                subtitle: Text(
                  toGallery
                      ? 'Saving media to Photos Gallery (ToolMate)'
                      : 'Saving media to app private storage',
                  style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                ),
                secondary: const _SettingsIconBadge(
                  icon: Remix.folder_3_fill,
                  color: AppUi.brandDeep,
                ),
                activeThumbColor: Colors.white,
                activeTrackColor: AppUi.brandDeep,
              );
            }),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              leading: const _SettingsIconBadge(
                icon: Remix.history_fill,
                color: AppUi.brandDeep,
              ),
              title: Text(
                'Download History',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'View and manage your past downloads',
                style: TextStyle(fontSize: 11.5, color: Colors.grey),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Colors.grey,
              ),
              onTap: () {
                if (Get.currentRoute == Routes.videoDownloader) {
                  Get.back();
                } else {
                  Get.toNamed(Routes.videoDownloader);
                }
                controller.changeTab(1); // Downloads tab
              },
            ),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            Obx(() => ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  leading: const _SettingsIconBadge(
                    icon: Remix.delete_bin_6_fill,
                    color: AppUi.brandDeep,
                  ),
                  title: Text(
                    'Clear Downloader Cache',
                    style: openSansSemiBold.copyWith(
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: Text(
                    'Current cache: ${controller.cacheSizeMB.value} MB',
                    style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  trailing: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: AppUi.brandDeep,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: controller.clearAppCache,
                    child: Text(
                      'Clear',
                      style: openSansBold.copyWith(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class _AppInfoAndSupportCard extends StatelessWidget {
  const _AppInfoAndSupportCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final dividerColor = isDark ? Colors.white10 : Colors.grey.shade200;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161B24) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.grey.shade200,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          children: [
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              leading: const _SettingsIconBadge(
                icon: Remix.star_fill,
                color: Color(0xFFFFB300),
              ),
              title: Text(
                'Rate Our App',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'If you like our app, please rate us',
                style: TextStyle(fontSize: 11.5, color: Colors.grey),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              onTap: () {
                Get.snackbar('Thank You!', 'App rating opened');
              },
            ),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              leading: const _SettingsIconBadge(
                icon: Remix.shield_user_fill,
                color: AppUi.brandDeep,
              ),
              title: Text(
                'Privacy Policy',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'Read our privacy policy & data safety',
                style: TextStyle(fontSize: 11.5, color: Colors.grey),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              onTap: () {},
            ),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              leading: const _SettingsIconBadge(
                icon: Remix.information_fill,
                color: AppUi.brandDeep,
              ),
              title: Text(
                'About Us',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'Toolmate v1.0.0 — All-in-one utilities',
                style: TextStyle(fontSize: 11.5, color: Colors.grey),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              onTap: () {},
            ),
            Divider(height: 1, indent: 62, endIndent: 14, color: dividerColor),
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              leading: const _SettingsIconBadge(
                icon: Remix.mail_open_fill,
                color: AppUi.brandDeep,
              ),
              title: Text(
                'Contact Us',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'Get support or send feedback',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareAppButton extends StatelessWidget {
  const _ShareAppButton();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        SharePlus.instance.share(
          ShareParams(text: 'Check out Toolmate - All-in-one utilities & media downloader!'),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: AppUi.brandHero,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppUi.brandDeep.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.share_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 10),
            Text(
              'Share Toolmate App',
              style: openSansBold.copyWith(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _SettingsIconBadge({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 19),
    );
  }
}

class _MiniFormatPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _MiniFormatPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppUi.brandDeep : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: openSansBold.copyWith(
            fontSize: 11.5,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white60 : Colors.black54),
          ),
        ),
      ),
    );
  }
}

class _SettingsDropdownPill<T> extends StatelessWidget {
  final T value;
  final bool isDark;
  final bool isExpanded;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _SettingsDropdownPill({
    required this.value,
    required this.isDark,
    this.isExpanded = false,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFF1F4F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.grey.shade200,
        ),
      ),
      child: DropdownButton<T>(
        value: value,
        isDense: true,
        isExpanded: isExpanded,
        underline: const SizedBox.shrink(),
        icon: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 16,
          color: AppUi.brandDeep,
        ),
        dropdownColor: isDark ? const Color(0xFF242B35) : Colors.white,
        style: openSansBold.copyWith(
          color: AppUi.brandDeep,
          fontSize: 12,
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}
