import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/app_ui.dart';
import '../../core/settings/app_settings_controller.dart';
import '../../core/style.dart';
import '../../routes/app_routes.dart';
import '../video_downloader/video_downloader_controller.dart';
import 'user_profile_controller.dart';

class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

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
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                onPressed: () => Get.back(),
              ),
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
                        .fade(duration: 400.ms, delay: 100.ms)
                        .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 100.ms),

                    const SizedBox(height: 24),

                    // 2. App & Downloader Preferences
                    const _SectionLabel(label: 'App & Downloader Preferences'),
                    const SizedBox(height: 10),
                    const _DownloaderSettingsCard()
                        .animate()
                        .fade(duration: 400.ms, delay: 200.ms)
                        .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 200.ms),

                    const SizedBox(height: 24),

                    // 3. Appearance & Language Section
                    _SectionLabel(label: 'appearance'.tr),
                    const SizedBox(height: 10),
                    const _ThemePickerCard()
                        .animate()
                        .fade(duration: 400.ms, delay: 300.ms)
                        .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 300.ms),
                    const SizedBox(height: 12),
                    const _LanguagePickerCard()
                        .animate()
                        .fade(duration: 400.ms, delay: 350.ms)
                        .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 350.ms),

                    const SizedBox(height: 24),

                    // 4. App Support & Info Section
                    const _SectionLabel(label: 'Support & Info'),
                    const SizedBox(height: 10),
                    const _AppInfoAndSupportCard()
                        .animate()
                        .fade(duration: 400.ms, delay: 400.ms)
                        .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 400.ms),

                    const SizedBox(height: 24),

                    // 5. Share App Button
                    const _ShareAppButton()
                        .animate()
                        .fade(duration: 400.ms, delay: 450.ms)
                        .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 450.ms),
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
    final cardBg = isDark ? const Color(0xFF1E1E2E) : Colors.white;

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
      AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E2E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.person_rounded, color: AppUi.brandDeep),
            const SizedBox(width: 8),
            Text(
              'Edit Profile',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[500])),
          ),
          FilledButton(
            onPressed: () async {
              await controller.updateName(nameTextController.text);
              await controller.updateBio(bioTextController.text);
              Get.back();
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppUi.brandDeep,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Save Profile'),
          ),
        ],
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
        color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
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
        color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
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
      Get.put(VideoDownloaderController());
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensureDownloaderController();
    final controller = Get.find<VideoDownloaderController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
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
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.star_rounded, color: Color(0xFFFFB300)),
              title: Text(
                'Rate Our App',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'If you like our app, please rate us',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              onTap: () {
                Get.snackbar('Thank You!', 'App rating opened');
              },
            ),
            const Divider(height: 1, color: Colors.white12),
            Obx(() => SwitchListTile(
                  value: controller.isNotificationsEnabled.value,
                  onChanged: (val) => controller.isNotificationsEnabled.value = val,
                  title: Text(
                    'Notifications',
                    style: openSansSemiBold.copyWith(
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: const Text(
                    'Get notified about downloads & updates',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  secondary: const Icon(Icons.notifications_active_rounded, color: AppUi.brandDeep),
                  activeThumbColor: AppUi.brandDeep,
                )),
            const Divider(height: 1, color: Colors.white12),
            Obx(() => SwitchListTile(
                  value: controller.isAutoDownloadEnabled.value,
                  onChanged: (val) => controller.isAutoDownloadEnabled.value = val,
                  title: Text(
                    'Auto Download',
                    style: openSansSemiBold.copyWith(
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: const Text(
                    'Start download automatically on link paste',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  secondary: const Icon(Icons.file_download_outlined, color: AppUi.brandDeep),
                  activeThumbColor: AppUi.brandDeep,
                )),
            const Divider(height: 1, color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.history_rounded, color: AppUi.brandDeep),
              title: Text(
                'Download History',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'View and manage your past downloads',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              onTap: () {
                if (Get.currentRoute == Routes.videoDownloader) {
                  Get.back();
                } else {
                  Get.toNamed(Routes.videoDownloader);
                }
                controller.currentTab.value = 1; // Downloads tab
              },
            ),
            const Divider(height: 1, color: Colors.white12),
            Obx(() => ListTile(
                  leading: const Icon(Icons.cleaning_services_rounded, color: AppUi.brandDeep),
                  title: Text(
                    'Clear Downloader Cache',
                    style: openSansSemiBold.copyWith(
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: Text(
                    'Current cache: ${controller.cacheSizeMB.value} MB',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  trailing: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppUi.brandDeep,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    ),
                    onPressed: controller.clearAppCache,
                    child: const Text('Clear', style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                )),
            const Divider(height: 1, color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.folder_special_rounded, color: AppUi.brandDeep),
              title: Text(
                'Download Location',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'Save files to Photos Gallery',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              trailing: const Icon(Icons.check_circle_rounded, color: Color(0xFF00E676), size: 18),
            ),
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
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
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.verified_user_rounded, color: AppUi.brandDeep),
              title: Text(
                'Privacy Policy',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'Read our privacy policy & data safety',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              onTap: () {},
            ),
            const Divider(height: 1, color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: AppUi.brandDeep),
              title: Text(
                'About Us',
                style: openSansSemiBold.copyWith(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: const Text(
                'Toolmate v1.0.0 — All-in-one utilities',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              onTap: () {},
            ),
            const Divider(height: 1, color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.mail_outline_rounded, color: AppUi.brandDeep),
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
