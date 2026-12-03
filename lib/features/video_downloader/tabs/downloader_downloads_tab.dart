import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../../../core/app_ui.dart';
import '../../../core/style.dart';
import '../video_downloader_controller.dart';
import '../video_model.dart';
import '../widgets/downloader_motion_widgets.dart';
import '../widgets/downloader_progress_dialog.dart';
import '../widgets/media_thumbnail_view.dart';

const _kBlue = AppUi.brandDeep; // Color(0xFF1565C0)
final _kBracketRegex = RegExp(r'\s*\[.*?\]');
final _kParenRegex = RegExp(r'\s*\(.*?\)$');

class DownloaderDownloadsTab extends StatelessWidget {
  final VideoDownloaderController controller;

  const DownloaderDownloadsTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // ── Header & Clear Action ───────────────────────────────────────────
        _buildHeader(context, isDark),
        const SizedBox(height: 10),

        // ── Search Bar ──────────────────────────────────────────────────────
        _buildSearchBar(context, isDark),
        const SizedBox(height: 10),

        // ── Animated Filter Tabs (All, Videos, Audio, Images) ───────────────
        _buildFilterChips(context, isDark),
        const SizedBox(height: 10),

        // ── Active Download Banner (when downloading in background) ─────────
        Obx(() {
          if (!controller.isDownloading.value) return const SizedBox.shrink();
          final p = controller.downloadProgress.value;
          final speed = controller.downloadSpeedMBps.value;
          final received = controller.downloadReceivedBytes.value;
          final total = controller.downloadTotalBytes.value;
          final trail = total > 0
              ? '${(p * 100).round()}%${speed > 0.05 ? " • ${speed.toStringAsFixed(1)} MB/s" : ""}'
              : controller.formatBytes(received);

          return Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _kBlue.withValues(alpha: isDark ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kBlue.withValues(alpha: 0.35)),
            ),
            child: MotionProgressBar(
              progress: p,
              indeterminate: total <= 0 && received > 0,
              icon: Icons.downloading_rounded,
              leadingText: controller.downloadStatusText.value,
              trailingText: trail,
            ),
          ).animate().fadeIn(duration: 200.ms);
        }),

        // ── Downloads Items List ────────────────────────────────────────────
        Expanded(
          child: Obx(() {
            final history = controller.downloadHistory;
            final filter = controller.selectedFilter.value;
            final query =
                controller.downloadsSearchQuery.value.toLowerCase().trim();

            final filteredList = history.where((v) {
              final isAudio = _isAudio(v);
              final isImg = v.isImage;
              final matchesFilter = switch (filter) {
                'Videos' => !isAudio && !isImg,
                'Audio' => isAudio,
                'Images' => isImg,
                _ => true,
              };
              if (!matchesFilter) return false;
              if (query.isNotEmpty) {
                return v.title.toLowerCase().contains(query) ||
                    v.platform.toLowerCase().contains(query);
              }
              return true;
            }).toList();

            if (filteredList.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.download_done_rounded,
                      size: 64,
                      color:
                          isDark ? Colors.grey.shade700 : Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      query.isNotEmpty
                          ? 'No matching downloads'
                          : 'No downloads found',
                      style: openSansSemiBold.copyWith(
                        color: isDark ? Colors.white70 : Colors.black87,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Downloaded videos, audio & images will appear here',
                      style: TextStyle(
                        color: isDark
                            ? Colors.grey.shade500
                            : Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 240.ms),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredList.length,
              itemBuilder: (context, index) {
                final video = filteredList[index];
                return _buildDownloadCard(context, video, isDark);
              },
            );
          }),
        ),

        // ── Storage Usage Gauge Widget ──────────────────────────────────────
        _buildStorageGaugeWidget(context, isDark),
      ],
    );
  }

  bool _isAudio(VideoModel v) =>
      v.mediaType == 'audio' ||
      v.savePath.endsWith('.m4a') ||
      v.savePath.endsWith('.mp3');

  Widget _buildHeader(BuildContext context, bool isDark) {
    final titleColor = isDark ? Colors.white : Colors.black87;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _kBlue.withValues(alpha: isDark ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.download_done_rounded,
                  color: _kBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Downloads',
                style: openSansBold.copyWith(color: titleColor, fontSize: 18),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Clear All',
            icon: Icon(
              Icons.delete_outline_rounded,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
            onPressed: () {
              if (controller.downloadHistory.isEmpty) {
                Get.snackbar('Downloads', 'Download history is already empty');
                return;
              }
              showClearHistoryDialog(context, controller.clearHistory);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : Colors.black87;
    final hintColor = isDark ? Colors.grey.shade500 : Colors.grey.shade400;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: isDark ? Colors.white54 : Colors.grey.shade500,
              size: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: (val) => controller.downloadsSearchQuery.value = val,
                style: TextStyle(color: textColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search downloads by title or platform...',
                  hintStyle: TextStyle(color: hintColor, fontSize: 12.5),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context, bool isDark) {
    final filters = ['All', 'Videos', 'Audio', 'Images'];

    return Obx(() {
      final selected = controller.selectedFilter.value;
      final history = controller.downloadHistory;

      int countFor(String f) => switch (f) {
            'Videos' =>
              history.where((v) => !_isAudio(v) && !v.isImage).length,
            'Audio' => history.where(_isAudio).length,
            'Images' => history.where((v) => v.isImage).length,
            _ => history.length,
          };

      return SizedBox(
        height: 36,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: filters.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final filter = filters[i];
            final isSelected = selected == filter;
            final count = countFor(filter);

            return GestureDetector(
              onTap: () => controller.selectedFilter.value = filter,
              child: AnimatedScale(
                scale: isSelected ? 1.0 : 0.96,
                duration: const Duration(milliseconds: 180),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _kBlue
                        : (isDark ? const Color(0xFF1A1F27) : Colors.white),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? _kBlue
                          : (isDark ? Colors.white12 : Colors.grey.shade300),
                    ),
                  ),
                  child: Row(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: isSelected
                            ? const Padding(
                                key: ValueKey('chk'),
                                padding: EdgeInsets.only(right: 4),
                                child: Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 13,
                                ),
                              )
                            : const SizedBox.shrink(key: ValueKey('nochk')),
                      ),
                      Text(
                        '$filter ($count)',
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : (isDark ? Colors.white70 : Colors.black87),
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildDownloadCard(
    BuildContext context,
    VideoModel video,
    bool isDark,
  ) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    final isAudio = _isAudio(video);
    final isImg = video.isImage;

    final cleanTitle = video.title
        .replaceAll(_kBracketRegex, '')
        .replaceAll(_kParenRegex, '')
        .trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUi.radiusMd),
          onTap: () => controller.openMedia(video),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Media Thumbnail / Audio Badge
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: isAudio
                      ? Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: AppUi.accentGradient(_kBlue),
                          ),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        )
                      : SizedBox(
                          width: 56,
                          height: 56,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              MediaThumbnailView(
                                networkUrl: video.thumbnailUrl,
                                videoUrl: video.url,
                                localPath: video.savePath,
                                isAudio: isAudio,
                                isImage: isImg,
                                width: 56,
                                height: 56,
                                maxWidth: 168,
                                fallback: Container(
                                  decoration: BoxDecoration(
                                    gradient: AppUi.accentGradient(_kBlue),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isImg
                                      ? Icons.image_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(width: 12),

                // Title, details, motion progress bar
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cleanTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: openSansSemiBold.copyWith(
                          color: titleColor,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Obx(() {
                        final fileSize = controller.getFileSize(video.savePath);
                        final kindLabel = isAudio
                            ? 'MP3'
                            : (isImg ? 'IMG' : 'MP4');
                        final plat = video.platform.isNotEmpty
                            ? ' • ${video.platform}'
                            : '';
                        return Text(
                          '$fileSize • $kindLabel$plat',
                          style: TextStyle(color: subtitleColor, fontSize: 11),
                        );
                      }),
                      const SizedBox(height: 8),
                      const MotionProgressBar(
                        progress: 1.0,
                        color: Color(0xFF00C853),
                        height: 5,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Actions Menu
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: isDark ? Colors.white60 : Colors.grey.shade600,
                    size: 20,
                  ),
                  color: isDark ? const Color(0xFF242B35) : Colors.white,
                  onSelected: (val) {
                    switch (val) {
                      case 'open':
                        controller.openMedia(video);
                      case 'details':
                        showMediaDetailsDialog(context, controller, video);
                      case 'share':
                        controller.shareVideo(video);
                      case 'copy':
                        controller.copyLink(video);
                      case 'delete':
                        controller.deleteVideo(video);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'open',
                      child: Text(
                        'Play / Open',
                        style: TextStyle(color: titleColor),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'details',
                      child: Text(
                        'Media Info',
                        style: TextStyle(color: titleColor),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'share',
                      child: Text(
                        'Share',
                        style: TextStyle(color: titleColor),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'copy',
                      child: Text(
                        'Copy Link',
                        style: TextStyle(color: titleColor),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStorageGaugeWidget(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Obx(() {
        final usedMB = controller.storageUsedMB.value;
        final totalGB = controller.storageTotalGB.value;
        final percent = controller.storagePercent.value.clamp(0.02, 1.0);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MotionProgressBar(
              progress: percent,
              height: 7,
              icon: Icons.storage_rounded,
              leadingText:
                  'Storage Used • ${usedMB.toStringAsFixed(1)} MB / ${totalGB.toStringAsFixed(0)} GB',
              trailingText: '${(percent * 100).toStringAsFixed(1)}%',
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Device storage utilization across downloaded media',
                style: TextStyle(color: subtitleColor, fontSize: 10.5),
              ),
            ),
          ],
        );
      }),
    );
  }
}
