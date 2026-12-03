import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/style.dart';
import '../video_downloader_controller.dart';
import '../video_model.dart';

class DownloaderMusicTab extends StatelessWidget {
  final VideoDownloaderController controller;

  const DownloaderMusicTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Header ──────────────────────────────────────────────────────────
        _buildHeader(context),
        const SizedBox(height: 12),

        // ── Filter Chips (All, Songs, Downloads) ───────────────────────────
        _buildFilterChips(context),
        const SizedBox(height: 12),

        // ── Music Search Bar ────────────────────────────────────────────────
        _buildSearchBar(context),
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
                    Icon(Icons.library_music_rounded, size: 64, color: Colors.grey.shade700),
                    const SizedBox(height: 12),
                    Text(
                      'No music files yet',
                      style: openSansSemiBold.copyWith(color: Colors.white70, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Downloaded MP3 & audio tracks will appear here',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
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
                return _buildAudioTrackTile(context, audio);
              },
            );
          }),
        ),

        // ── Download More Music Action Button ───────────────────────────────
        _buildDownloadMoreMusicButton(context),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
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
                  color: const Color(0xFF7C4DFF).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.music_note_rounded, color: Color(0xFF7C4DFF), size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'My Music',
                style: openSansBold.copyWith(color: Colors.white, fontSize: 18),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white70),
            onPressed: () {
              controller.clearHistory();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context) {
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
              color: isSelected ? const Color(0xFF7C4DFF) : const Color(0xFF14141A),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? const Color(0xFF7C4DFF) : Colors.white12,
              ),
            ),
            child: Text(
              filters[i],
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF14141A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: Colors.white54, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: (val) => controller.musicSearchQuery.value = val,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search your music...',
                  hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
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

  Widget _buildAudioTrackTile(BuildContext context, VideoModel audio) {
    final fileSize = controller.getFileSize(audio.savePath);
    final cleanTitle = audio.title
        .replaceAll(RegExp(r'\s*\[.*?\]'), '')
        .replaceAll(RegExp(r'\s*\(.*?\)$'), '')
        .trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF14141A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7C4DFF), Color(0xFF651FFF)],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 24),
        ),
        title: Text(
          cleanTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: openSansSemiBold.copyWith(color: Colors.white, fontSize: 14),
        ),
        subtitle: Text(
          '$fileSize • ${audio.platform.isNotEmpty ? audio.platform : "MP3 Audio"}',
          style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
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
                  color: const Color(0xFF7C4DFF).withValues(alpha: 0.2),
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Color(0xFF7C4DFF), size: 20),
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white54, size: 20),
              color: const Color(0xFF1C1C24),
              onSelected: (val) {
                if (val == 'share') controller.shareVideo(audio);
                if (val == 'delete') controller.deleteVideo(audio);
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(value: 'share', child: Text('Share', style: TextStyle(color: Colors.white))),
                const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDownloadMoreMusicButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GestureDetector(
        onTap: () {
          controller.currentTab.value = 0; // Switch to Home tab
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
