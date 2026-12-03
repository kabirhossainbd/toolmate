import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/app_ui.dart';
import 'tabs/downloader_downloads_tab.dart';
import 'tabs/downloader_home_tab.dart';
import 'tabs/downloader_music_tab.dart';
import 'tabs/downloader_settings_tab.dart';
import 'video_downloader_controller.dart';

class VideoDownloaderScreen extends GetView<VideoDownloaderController> {
  const VideoDownloaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppUi.gradientScaffold(
      context: context,
      appBar: const PreferredSize(
        preferredSize: Size.zero,
        child: SizedBox.shrink(),
      ),
      extendBodyBehindAppBar: false,
      body: SafeArea(
        child: Column(
          children: [
            // ── Main Body with 4 Tab Screens ──────────────────────────────────
            Expanded(
              child: Obx(() {
                switch (controller.currentTab.value) {
                  case 0:
                    return DownloaderHomeTab(controller: controller);
                  case 1:
                    return DownloaderDownloadsTab(controller: controller);
                  case 2:
                    return DownloaderMusicTab(controller: controller);
                  case 3:
                    return DownloaderSettingsTab(controller: controller);
                  default:
                    return DownloaderHomeTab(controller: controller);
                }
              }),
            ),

            // ── Glassmorphism 4-Tab Bottom Navigation Bar ────────────────────
            _buildBottomNavigationBar(context),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF101014),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Obx(() {
        final current = controller.currentTab.value;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.home_rounded, 'Home', current),
            _buildNavItem(1, Icons.download_rounded, 'Downloads', current),
            _buildNavItem(2, Icons.music_note_rounded, 'Music', current),
            _buildNavItem(3, Icons.settings_rounded, 'Settings', current),
          ],
        );
      }),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, int currentTab) {
    final isSelected = index == currentTab;
    return GestureDetector(
      onTap: () => controller.currentTab.value = index,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? const Color(0xFF7C4DFF) : Colors.white38,
            size: 22,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? const Color(0xFF7C4DFF) : Colors.white38,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 3,
            width: isSelected ? 20 : 0,
            decoration: BoxDecoration(
              color: const Color(0xFF7C4DFF),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
