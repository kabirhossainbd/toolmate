import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';

import '../../core/app_ui.dart';
import '../../core/style.dart';
import '../../core/widgets/liquid_nav_bar.dart';
import '../../core/widgets/smooth_tab_body.dart';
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
    final tabs = [
      DownloaderHomeTab(controller: controller),
      DownloaderDownloadsTab(controller: controller),
      DownloaderMusicTab(controller: controller),
    ];

    return AppUi.gradientScaffold(
      context: context,
      appBar: _buildAppBar(context),
      extendBodyBehindAppBar: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Main Body with Pre-warmed Smooth Tab Transitions ──────────────
            Expanded(
              child: Obx(
                () => SmoothTabBody(
                  currentIndex: controller.currentTab.value,
                  prewarmIndices: const [1],
                  children: tabs,
                ),
              ),
            ),

            // ── Water Drop Liquid Navigation Bar ──────────────────────────────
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
    final navBg = isDark ? const Color(0xFF131822) : Colors.white;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Obx(() {
          final current = controller.currentTab.value;
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: LiquidNavBar(
              backgroundColor: navBg,
              waterDropColor: _kBlue,
              inactiveIconColor: isDark
                  ? Colors.white54
                  : _kBlue.withValues(alpha: 0.65),
              contentHeight: 49.0,
              bottomPadding: 14.0,
              iconSize: 25.0,
              selectedIndex: current,
              onItemSelected: controller.changeTab,
              items: const [
                LiquidNavItem(
                  filledIcon: Remix.links_fill,
                  outlinedIcon: Remix.links_line,
                ),
                LiquidNavItem(
                  filledIcon: Remix.download_2_fill,
                  outlinedIcon: Remix.download_2_line,
                ),
                LiquidNavItem(
                  filledIcon: Remix.music_2_fill,
                  outlinedIcon: Remix.music_2_line,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
