import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_ui.dart';
import '../../../core/style.dart';
import '../video_downloader_controller.dart';
import '../video_model.dart';

const _kBlue = AppUi.brandDeep; // Color(0xFF1565C0)

class DownloaderMusicTab extends StatelessWidget {
  final VideoDownloaderController controller;

  const DownloaderMusicTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // ── Header ──────────────────────────────────────────────────────────
        _buildHeader(context, isDark),
        const SizedBox(height: 12),

        // ── Filter Chips (All, Songs, Downloads) ───────────────────────────
        _buildFilterChips(context, isDark),
        const SizedBox(height: 12),

        // ── Music Search Bar ────────────────────────────────────────────────
        _buildSearchBar(context, isDark),
        const SizedBox(height: 12),

        // ── Audio Tracks List ───────────────────────────────────────────────
        Expanded(
          child: Obx(() {
            final query = controller.musicSearchQuery.value.toLowerCase().trim();
            final audioList = controller.downloadHistory.where((v) {
              final isAudio = v.mediaType == 'audio' ||
                  v.savePath.endsWith('.m4a') ||
                  v.savePath.endsWith('.mp3');
              if (!isAudio) return false;
              if (query.isNotEmpty) {
                return v.title.toLowerCase().contains(query);
              }
              return true;
            }).toList();

            if (audioList.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.library_music_rounded,
                        size: 64, color: isDark ? Colors.grey.shade700 : Colors.grey.shade400),
                    const SizedBox(height: 12),
                    Text(
                      'No music files yet',
                      style: openSansSemiBold.copyWith(
                          color: isDark ? Colors.white70 : Colors.black87, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Downloaded MP3 & audio tracks will appear here',
                      style: TextStyle(
                          color: isDark ? Colors.grey.shade500 : Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: audioList.length,
              itemBuilder: (context, index) {
                final audio = audioList[index];
                return _buildAudioTrackTile(context, audio, isDark);
              },
            );
          }),
        ),

        // ── Download More Music Action Button ───────────────────────────────
        _buildDownloadMoreMusicButton(context),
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
                  color: _kBlue.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.music_note_rounded, color: _kBlue, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'My Music',
                style: openSansBold.copyWith(color: titleColor, fontSize: 18),
              ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: isDark ? Colors.white70 : Colors.black54),
            onPressed: () {
              controller.clearHistory();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context, bool isDark) {
    final filters = ['All', 'Songs', 'Downloads'];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final isSelected = i == 0;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? _kBlue
                  : (isDark ? const Color(0xFF1A1F27) : Colors.white),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? _kBlue : (isDark ? Colors.white12 : Colors.grey.shade300),
              ),
            ),
            child: Text(
              filters[i],
              style: TextStyle(
                color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : Colors.black87;
    final hintColor = isDark ? Colors.grey.shade500 : Colors.grey.shade400;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded,
                color: isDark ? Colors.white54 : Colors.grey.shade500, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: (val) => controller.musicSearchQuery.value = val,
                style: TextStyle(color: textColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search your music...',
                  hintStyle: TextStyle(color: hintColor, fontSize: 13),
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

  Widget _buildAudioTrackTile(BuildContext context, VideoModel audio, bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    final fileSize = controller.getFileSize(audio.savePath);
    final cleanTitle = audio.title
        .replaceAll(RegExp(r'\s*\[.*?\]'), '')
        .replaceAll(RegExp(r'\s*\(.*?\)$'), '')
        .trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: AppUi.accentGradient(_kBlue),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 24),
          ),
          title: Text(
            cleanTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: openSansSemiBold.copyWith(color: titleColor, fontSize: 14),
          ),
          subtitle: Text(
            '$fileSize • ${audio.platform.isNotEmpty ? audio.platform : "MP3 Audio"}',
            style: TextStyle(color: subtitleColor, fontSize: 11),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () => controller.openMedia(audio),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _kBlue.withValues(alpha: isDark ? 0.2 : 0.12),
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: _kBlue, size: 20),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded,
                    color: isDark ? Colors.white54 : Colors.grey.shade600, size: 20),
                color: isDark ? const Color(0xFF242B35) : Colors.white,
                onSelected: (val) {
                  if (val == 'share') controller.shareVideo(audio);
                  if (val == 'delete') controller.deleteVideo(audio);
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'share',
                    child: Text('Share',
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDownloadMoreMusicButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GestureDetector(
        onTap: () {
          controller.currentTab.value = 0; // Switch to Insert Link tab
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: AppUi.accentGradient(_kBlue),
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppUi.softGlow(_kBlue, opacity: 0.35),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.download_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'Download More Music',
                style: openSansBold.copyWith(color: Colors.white, fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
