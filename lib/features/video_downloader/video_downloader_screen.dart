import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';

import '../../core/app_ui.dart';
import '../../core/style.dart';
import '../../core/widgets/liquid_nav_bar.dart';
import '../../core/widgets/smooth_tab_body.dart';
import 'tabs/downloader_downloads_tab.dart';
import 'tabs/downloader_home_tab.dart';
import 'tabs/downloader_music_tab.dart';
import 'video_downloader_controller.dart';
import 'widgets/downloader_progress_dialog.dart';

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
            // ── Persistent In-App Active/Paused Download Bar ───────────────────
            ActiveDownloadBanner(controller: controller),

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

/// Persistent in-app download progress bar with Pause / Resume / Cancel
/// controls so users can manage active/paused background downloads even after
/// minimizing or reopening the app from notifications.
class ActiveDownloadBanner extends StatelessWidget {
  final VideoDownloaderController controller;

  const ActiveDownloadBanner({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Obx(() {
      final downloading = controller.isDownloading.value;
      final paused = controller.isPaused.value;
      if (!downloading && !paused) {
        return const SizedBox.shrink();
      }

      final progress = controller.downloadProgress.value.clamp(0.0, 1.0);
      final received = controller.downloadReceivedBytes.value;
      final total = controller.downloadTotalBytes.value;
      final speed = controller.downloadSpeedMBps.value;
      final title = controller.activeDownloadTitle.value.isNotEmpty
          ? controller.activeDownloadTitle.value
          : (controller.selectedMedia.value?.title ?? 'Downloading Media');
      final pct = (progress * 100).round();
      final sizeLabel = total > 0
          ? '${controller.formatBytes(received)} / ${controller.formatBytes(total)}'
          : controller.formatBytes(received);
      final subtitle = paused
          ? 'Paused • ${total > 0 ? '$pct% • ' : ''}$sizeLabel'
          : '${total > 0 ? '$pct% • ' : 'Downloading • '}$sizeLabel${speed > 0.05 ? ' • ${speed.toStringAsFixed(1)} MB/s' : ''}';
      final accent = paused ? Colors.amber.shade700 : _kBlue;

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
        child: Material(
          color: isDark ? const Color(0xFF171D28) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          elevation: isDark ? 0 : 2,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => showDownloadingDialog(context, controller),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: accent.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          paused
                              ? Icons.pause_rounded
                              : Icons.downloading_rounded,
                          color: accent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: openSansSemiBold.copyWith(
                                fontSize: 13,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: openSansMedium.copyWith(
                                fontSize: 11.5,
                                color: isDark
                                    ? Colors.white70
                                    : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: paused ? 'Resume' : 'Pause',
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          if (paused) {
                            controller.resumeDownload();
                          } else {
                            controller.pauseDownload();
                          }
                        },
                        icon: Icon(
                          paused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          color: paused ? Colors.green : _kBlue,
                          size: 22,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cancel',
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: controller.cancelDownload,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.redAccent,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (!paused && total <= 0) ? null : progress,
                      minHeight: 4.5,
                      backgroundColor: accent.withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
