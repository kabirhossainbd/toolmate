import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_ui.dart';
import '../../../core/style.dart';
import '../video_downloader_controller.dart';
import '../video_model.dart';

const _kBlue = AppUi.brandDeep; // Color(0xFF1565C0)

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
        const SizedBox(height: 12),

        // ── Filter Chips (All, Completed, Downloading, Failed) ──────────────
        _buildFilterChips(context, isDark),
        const SizedBox(height: 12),

        // ── Downloads Items List ────────────────────────────────────────────
        Expanded(
          child: Obx(() {
            final history = controller.downloadHistory;
            final filter = controller.selectedFilter.value;

            final filteredList = history.where((v) {
              if (filter == 'Completed') return true;
              if (filter == 'Downloading') return false;
              if (filter == 'Failed') return false;
              return true;
            }).toList();

            if (filteredList.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.download_done_rounded,
                        size: 64, color: isDark ? Colors.grey.shade700 : Colors.grey.shade400),
                    const SizedBox(height: 12),
                    Text(
                      'No downloads found',
                      style: openSansSemiBold.copyWith(
                          color: isDark ? Colors.white70 : Colors.black87, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Downloaded videos and audio will appear here',
                      style: TextStyle(
                          color: isDark ? Colors.grey.shade500 : Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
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
                child: const Icon(Icons.download_done_rounded, color: _kBlue, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'Downloads',
                style: openSansBold.copyWith(color: titleColor, fontSize: 18),
              ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: isDark ? Colors.white70 : Colors.black54),
            onPressed: () {
              Get.defaultDialog(
                title: 'Clear All',
                middleText: 'Remove all downloaded history items?',
                textConfirm: 'Clear All',
                textCancel: 'Cancel',
                confirmTextColor: Colors.white,
                buttonColor: Colors.red,
                onConfirm: () {
                  controller.clearHistory();
                  Get.back();
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context, bool isDark) {
    final filters = ['All', 'Completed', 'Downloading', 'Failed'];

    return Obx(() {
      final selected = controller.selectedFilter.value;
      final totalCount = controller.downloadHistory.length;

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
            final label = filter == 'All' ? 'All ($totalCount)' : filter;

            return GestureDetector(
              onTap: () => controller.selectedFilter.value = filter,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _kBlue
                      : (isDark ? const Color(0xFF1A1F27) : Colors.white),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? _kBlue : (isDark ? Colors.white12 : Colors.grey.shade300),
                  ),
                ),
                child: Row(
                  children: [
                    if (filter == 'Completed' && isSelected) ...[
                      const Icon(Icons.check_rounded, color: Colors.white, size: 14),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildDownloadCard(BuildContext context, VideoModel video, bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    final isAudio = video.mediaType == 'audio' ||
        video.savePath.endsWith('.m4a') ||
        video.savePath.endsWith('.mp3');

    final fileSize = controller.getFileSize(video.savePath);
    final cleanTitle = video.title
        .replaceAll(RegExp(r'\s*\[.*?\]'), '')
        .replaceAll(RegExp(r'\s*\(.*?\)$'), '')
        .trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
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
                        child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 28),
                      )
                    : SizedBox(
                        width: 56,
                        height: 56,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(color: Colors.grey.shade900),
                            if (video.thumbnailUrl.isNotEmpty)
                              Image.network(video.thumbnailUrl, fit: BoxFit.cover, width: 56, height: 56),
                            const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 24),
                          ],
                        ),
                      ),
              ),
              const SizedBox(width: 12),

              // Title, details, progress
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cleanTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: openSansSemiBold.copyWith(color: titleColor, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$fileSize • ${isAudio ? "MP3" : "MP4"}',
                      style: TextStyle(color: subtitleColor, fontSize: 11),
                    ),
                    const SizedBox(height: 8),

                    // Progress bar (100% completed)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: const LinearProgressIndicator(
                        value: 1.0,
                        backgroundColor: Colors.white12,
                        color: _kBlue,
                        minHeight: 5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Completed Green Checkmark
              GestureDetector(
                onTap: () => controller.openMedia(video),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF00E676),
                  ),
                  child: const Icon(Icons.check_rounded, color: Colors.black, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStorageGaugeWidget(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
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
        final percent = controller.storagePercent.value;

        return Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _kBlue.withValues(alpha: isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.folder_rounded, color: _kBlue, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Storage Used',
                    style: openSansBold.copyWith(color: titleColor, fontSize: 13),
                  ),
                  Text(
                    '${usedMB.toStringAsFixed(1)} MB / ${totalGB.toStringAsFixed(0)} GB',
                    style: TextStyle(color: subtitleColor, fontSize: 11),
                  ),
                ],
              ),
            ),

            // Circular Gauge Indicator
            SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: percent > 0 ? percent : 0.02,
                    strokeWidth: 4,
                    backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                    color: _kBlue,
                  ),
                  Text(
                    '${(percent * 100).toStringAsFixed(1)}%',
                    style: TextStyle(color: titleColor, fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}
