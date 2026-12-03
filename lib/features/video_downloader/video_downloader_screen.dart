import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/app_ui.dart';
import '../../core/style.dart';
import '../../routes/app_routes.dart';
import 'tabs/downloader_downloads_tab.dart';
import 'tabs/downloader_home_tab.dart';
import 'tabs/downloader_music_tab.dart';
import 'video_downloader_controller.dart';

const _kBlue = AppUi.brandDeep; // Color(0xFF1565C0) - Toolmate Brand Blue

class VideoDownloaderScreen extends GetView<VideoDownloaderController> {
  const VideoDownloaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppUi.gradientScaffold(
      context: context,
      appBar: _buildAppBar(context),
      extendBodyBehindAppBar: false,
      body: SafeArea(
        child: Column(
          children: [
            // ── Main Body with 3 Tab Screens ──────────────────────────────────
            Expanded(
              child: Obx(() {
                switch (controller.currentTab.value) {
                  case 0:
                    return DownloaderHomeTab(controller: controller);
                  case 1:
                    return DownloaderDownloadsTab(controller: controller);
                  case 2:
                    return DownloaderMusicTab(controller: controller);
                  default:
                    return DownloaderHomeTab(controller: controller);
                }
              }),
            ),

            // ── Toolmate Glassmorphism 3-Tab Bottom Navigation Bar ───────────
            _buildBottomNavigationBar(context),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark ? Colors.white : Colors.black87;
    final titleColor = isDark ? Colors.white : Colors.black87;

    return AppBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      leadingWidth: 0,
      leading: const SizedBox(),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: iconColor, size: 20),
            onPressed: () => Get.back(),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: AppUi.accentGradient(_kBlue),
              borderRadius: BorderRadius.circular(10),
              boxShadow: AppUi.softGlow(_kBlue, opacity: 0.35),
            ),
            child: const Icon(Icons.download_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 8),
          Text(
            'Video Downloader',
            style: openSansBold.copyWith(
              color: titleColor,
              fontSize: 16,
            ),
          ),
        ],
      ),
      centerTitle: false,
      actions: [
        IconButton(
          icon: Icon(Icons.settings_outlined, color: iconColor),
          tooltip: 'Toolmate Settings',
          onPressed: () => Get.toNamed(Routes.userProfile),
        ),
      ],
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg = isDark ? const Color(0xFF14141A) : Colors.white;
    final borderCol = isDark ? Colors.white12 : Colors.grey.shade200;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: navBg,
        border: Border(
          top: BorderSide(color: borderCol),
        ),
      ),
      child: Obx(() {
        final current = controller.currentTab.value;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.link_rounded, 'Insert Link', current, isDark),
            _buildNavItem(1, Icons.download_rounded, 'Downloads', current, isDark),
            _buildNavItem(2, Icons.music_note_rounded, 'Music', current, isDark),
          ],
        );
      }),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, int currentTab, bool isDark) {
    final isSelected = index == currentTab;
    final unselectedColor = isDark ? Colors.white38 : Colors.grey.shade500;

    return GestureDetector(
      onTap: () => controller.currentTab.value = index,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? _kBlue : unselectedColor,
            size: 22,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? _kBlue : unselectedColor,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 3,
            width: isSelected ? 24 : 0,
            decoration: BoxDecoration(
              color: _kBlue,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
