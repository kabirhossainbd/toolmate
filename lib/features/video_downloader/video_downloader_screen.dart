import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';
import 'package:water_drop_nav_bar/water_drop_nav_bar.dart';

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
        bottom: false,
        child: Column(
          children: [
            // ── Main Body PageView with Silky Smooth Transitions ──────────────
            Expanded(
              child: PageView(
                controller: controller.downloaderPageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) {
                  controller.currentTab.value = index;
                },
                children: [
                  DownloaderHomeTab(controller: controller),
                  DownloaderDownloadsTab(controller: controller),
                  DownloaderMusicTab(controller: controller),
                ],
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
    final navBg = isDark ? const Color(0xFF141923) : Colors.white;

    return Obx(() {
      final current = controller.currentTab.value;
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: WaterDropNavBar(
          backgroundColor: navBg,
          waterDropColor: _kBlue,
          bottomPadding: 8.0,
          iconSize: 26.0,
          selectedIndex: current,
          onItemSelected: (index) {
            controller.changeTab(index);
          },
          barItems: [
            BarItem(
              filledIcon: Remix.links_fill,
              outlinedIcon: Remix.links_line,
            ),
            BarItem(
              filledIcon: Remix.download_2_fill,
              outlinedIcon: Remix.download_2_line,
            ),
            BarItem(
              filledIcon: Remix.music_2_fill,
              outlinedIcon: Remix.music_2_line,
            ),
          ],
        ),
      );
    });
  }
}
