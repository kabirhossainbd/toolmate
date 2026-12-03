import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/style.dart';
import '../video_downloader_controller.dart';

class DownloaderSettingsTab extends StatelessWidget {
  final VideoDownloaderController controller;

  const DownloaderSettingsTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── App Header Card with Free Forever Badge ──────────────────────
          _buildAppBanner(context),
          const SizedBox(height: 16),

          // ── Rate Our App Option ──────────────────────────────────────────
          _buildSettingsCard(
            context,
            children: [
              _buildTile(
                icon: Icons.star_rounded,
                iconColor: const Color(0xFFFFB300),
                title: 'Rate Our App',
                subtitle: 'If you like our app, please rate us',
                onTap: () {
                  Get.snackbar('Thank You!', 'App rating opened');
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Preferences Toggles ──────────────────────────────────────────
          _buildSettingsCard(
            context,
            children: [
              Obx(() => _buildSwitchTile(
                    icon: Icons.notifications_active_rounded,
                    iconColor: const Color(0xFF7C4DFF),
                    title: 'Notifications',
                    subtitle: 'Get notified about downloads',
                    value: controller.isNotificationsEnabled.value,
                    onChanged: (val) => controller.isNotificationsEnabled.value = val,
                  )),
              const Divider(color: Colors.white12, height: 1),
              Obx(() => _buildSwitchTile(
                    icon: Icons.file_download_outlined,
                    iconColor: const Color(0xFF7C4DFF),
                    title: 'Auto Download',
                    subtitle: 'Start download automatically',
                    value: controller.isAutoDownloadEnabled.value,
                    onChanged: (val) => controller.isAutoDownloadEnabled.value = val,
                  )),
              const Divider(color: Colors.white12, height: 1),
              Obx(() => _buildSwitchTile(
                    icon: Icons.palette_rounded,
                    iconColor: const Color(0xFF7C4DFF),
                    title: 'Dark Mode',
                    subtitle: 'Keep using dark theme',
                    value: controller.isDarkMode.value,
                    onChanged: (val) => controller.isDarkMode.value = val,
                  )),
              const Divider(color: Colors.white12, height: 1),
              _buildTile(
                icon: Icons.language_rounded,
                iconColor: const Color(0xFF7C4DFF),
                title: 'Language',
                subtitle: 'Select your language',
                trailingText: 'English',
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Storage & History Options ────────────────────────────────────
          _buildSettingsCard(
            context,
            children: [
              _buildTile(
                icon: Icons.folder_special_rounded,
                iconColor: const Color(0xFF7C4DFF),
                title: 'Download Location',
                subtitle: 'Save files to Photos Gallery',
                onTap: () {},
              ),
              const Divider(color: Colors.white12, height: 1),
              Obx(() => _buildTile(
                    icon: Icons.cleaning_services_rounded,
                    iconColor: const Color(0xFF7C4DFF),
                    title: 'Clear Cache',
                    subtitle: 'Free up storage space',
                    trailingText: '${controller.cacheSizeMB.value} MB',
                    onTap: () {
                      controller.clearAppCache();
                    },
                  )),
              const Divider(color: Colors.white12, height: 1),
              _buildTile(
                icon: Icons.history_rounded,
                iconColor: const Color(0xFF7C4DFF),
                title: 'Download History',
                subtitle: 'View your past downloads',
                onTap: () {
                  controller.currentTab.value = 1; // Switch to downloads
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── About & Support ──────────────────────────────────────────────
          _buildSettingsCard(
            context,
            children: [
              _buildTile(
                icon: Icons.verified_user_rounded,
                iconColor: const Color(0xFF7C4DFF),
                title: 'Privacy Policy',
                subtitle: 'Read our privacy policy',
                onTap: () {},
              ),
              const Divider(color: Colors.white12, height: 1),
              _buildTile(
                icon: Icons.info_outline_rounded,
                iconColor: const Color(0xFF7C4DFF),
                title: 'About Us',
                subtitle: 'Learn more about Toolmate app',
                onTap: () {},
              ),
              const Divider(color: Colors.white12, height: 1),
              _buildTile(
                icon: Icons.mail_outline_rounded,
                iconColor: const Color(0xFF7C4DFF),
                title: 'Contact Us',
                subtitle: 'Get in touch with us',
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Share App Neon Button ─────────────────────────────────────────
          _buildShareAppButton(context),
        ],
      ),
    );
  }

  Widget _buildAppBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF14141A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7C4DFF), Color(0xFF651FFF)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.movie_creation_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Video Downloader',
                  style: openSansBold.copyWith(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(
                  'Download • Save • Enjoy',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF00E676).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF00E676)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Color(0xFF00E676), size: 12),
                const SizedBox(width: 4),
                Text(
                  'Free Forever',
                  style: openSansBold.copyWith(color: const Color(0xFF00E676), fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard(BuildContext context, {required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF14141A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: iconColor, size: 22),
      title: Text(title, style: openSansSemiBold.copyWith(color: Colors.white, fontSize: 14)),
      subtitle: Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null) ...[
            Text(trailingText, style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
            const SizedBox(width: 4),
          ],
          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white38, size: 14),
        ],
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor, size: 22),
      title: Text(title, style: openSansSemiBold.copyWith(color: Colors.white, fontSize: 14)),
      subtitle: Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
      trailing: Switch(
        value: value,
        activeThumbColor: const Color(0xFF7C4DFF),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildShareAppButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        SharePlus.instance.share(
          ShareParams(text: 'Check out Toolmate - Fast Video & Music Downloader!'),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7C4DFF), Color(0xFF651FFF)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C4DFF).withValues(alpha: 0.35),
              blurRadius: 12,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.exit_to_app_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              'Share App',
              style: openSansBold.copyWith(color: Colors.white, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}
