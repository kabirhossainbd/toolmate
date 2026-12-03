import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_ui.dart';
import '../../../core/style.dart';
import '../../../routes/app_routes.dart';
import '../social_media_service.dart';
import '../video_downloader_controller.dart';
import '../widgets/downloader_progress_dialog.dart';

const _kBlue = AppUi.brandDeep; // Color(0xFF1565C0)

class DownloaderHomeTab extends StatelessWidget {
  final VideoDownloaderController controller;

  const DownloaderHomeTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── App Banner Header ──────────────────────────────────────────────
          _buildAppHeader(context, isDark),
          const SizedBox(height: 16),

          // ── URL Input Container ───────────────────────────────────────────
          _buildUrlInputContainer(context, isDark),
          const SizedBox(height: 12),

          // ── Supported Platforms ───────────────────────────────────────────
          _buildPlatformBadges(context, isDark),
          const SizedBox(height: 16),

          // ── Select Format Card (Video MP4 / Audio MP3) ───────────────────
          _buildFormatSelector(context, isDark),
          const SizedBox(height: 16),

          // ── Select Resolution List ────────────────────────────────────────
          _buildResolutionSelector(context, isDark),
          const SizedBox(height: 20),

          // ── Download Now Action Button ────────────────────────────────────
          _buildDownloadNowButton(context),
          const SizedBox(height: 20),

          // ── Native Banner Ad Container ────────────────────────────────────
          _buildAdContainer(context, isDark),
        ],
      ),
    );
  }

  Widget _buildAppHeader(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: AppUi.accentGradient(_kBlue),
              borderRadius: BorderRadius.circular(12),
              boxShadow: AppUi.softGlow(_kBlue, opacity: 0.3),
            ),
            child: const Icon(Icons.download_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Video ',
                      style: openSansBold.copyWith(color: titleColor, fontSize: 16),
                    ),
                    Text(
                      'Downloader',
                      style: openSansBold.copyWith(
                        color: _kBlue,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Download your media easily & fast',
                  style: TextStyle(color: subtitleColor, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: titleColor),
            onPressed: () {
              Get.toNamed(Routes.userProfile); // Main App Settings
            },
          ),
        ],
      ),
    );
  }

  Widget _buildUrlInputContainer(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade300;
    final textColor = isDark ? Colors.white : Colors.black87;
    final hintColor = isDark ? Colors.grey.shade500 : Colors.grey.shade400;

    return Container(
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
              const Icon(Icons.link_rounded, color: _kBlue, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller.textEditingController,
                  onChanged: (val) {
                    controller.urlController.value = val;
                    controller.updatePlatformFromUrl(val);
                  },
                  style: TextStyle(color: textColor, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Paste your video or audio link...',
                    hintStyle: TextStyle(color: hintColor, fontSize: 13),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              Obx(() {
                if (controller.urlController.value.isNotEmpty) {
                  return IconButton(
                    icon: Icon(Icons.close_rounded,
                        color: isDark ? Colors.white54 : Colors.grey.shade600,
                        size: 20),
                    onPressed: () {
                      controller.textEditingController.clear();
                      controller.urlController.value = '';
                      controller.clearPreview();
                    },
                  );
                }
                return const SizedBox.shrink();
              }),
              GestureDetector(
                onTap: controller.pasteFromClipboard,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: AppUi.accentGradient(_kBlue),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Paste',
                    style: openSansBold.copyWith(color: Colors.white, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformBadges(BuildContext context, bool isDark) {
    final platforms = SocialMediaService.supportedPlatforms;
    return Obx(() {
      final selectedIndex = controller.detectedPlatformIndex.value;
      return SizedBox(
        height: 32,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: platforms.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final isSelected = i == selectedIndex;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? _kBlue.withValues(alpha: isDark ? 0.25 : 0.12)
                    : (isDark ? const Color(0xFF1A1F27) : Colors.white),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? _kBlue : (isDark ? Colors.white12 : Colors.grey.shade300),
                ),
              ),
              child: Text(
                platforms[i],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? _kBlue : (isDark ? Colors.white70 : Colors.black54),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildFormatSelector(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Format',
            style: openSansBold.copyWith(color: titleColor, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Obx(() {
            final isVideo = controller.selectedFormat.value == 'video';
            return Row(
              children: [
                // Video Format Card
                Expanded(
                  child: GestureDetector(
                    onTap: () => controller.selectedFormat.value = 'video',
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: isVideo
                            ? _kBlue.withValues(alpha: isDark ? 0.2 : 0.1)
                            : (isDark ? const Color(0xFF242B35) : Colors.grey.shade100),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isVideo ? _kBlue : (isDark ? Colors.white12 : Colors.grey.shade300),
                          width: isVideo ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: _kBlue,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 16),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Video',
                            style: openSansSemiBold.copyWith(
                              color: isDark ? Colors.white : Colors.black87,
                              fontSize: 13,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isVideo ? _kBlue : (isDark ? Colors.white12 : Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'MP4',
                              style: TextStyle(
                                color: isVideo ? Colors.white : (isDark ? Colors.white70 : Colors.black54),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Audio Format Card
                Expanded(
                  child: GestureDetector(
                    onTap: () => controller.selectedFormat.value = 'audio',
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: !isVideo
                            ? _kBlue.withValues(alpha: isDark ? 0.2 : 0.1)
                            : (isDark ? const Color(0xFF242B35) : Colors.grey.shade100),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: !isVideo ? _kBlue : (isDark ? Colors.white12 : Colors.grey.shade300),
                          width: !isVideo ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: _kBlue,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.audiotrack_rounded, color: Colors.white, size: 16),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Audio',
                            style: openSansSemiBold.copyWith(
                              color: isDark ? Colors.white : Colors.black87,
                              fontSize: 13,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: !isVideo ? _kBlue : (isDark ? Colors.white12 : Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'MP3',
                              style: TextStyle(
                                color: !isVideo ? Colors.white : (isDark ? Colors.white70 : Colors.black54),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildResolutionSelector(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;

    final defaultResolutions = [
      '1080p HD',
      '720p',
      '480p',
      '360p',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Resolution',
            style: openSansBold.copyWith(color: titleColor, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Obx(() {
            final selected = controller.selectedStream.value;
            final media = controller.selectedMedia.value;
            final streams = media?.streams ?? [];
            final displayList = streams.isNotEmpty
                ? streams.where((s) => !s.isAudioOnly).map((s) => s.qualityLabel).toList()
                : defaultResolutions;

            return Column(
              children: displayList.map((resLabel) {
                final isSelected = selected != null
                    ? selected.qualityLabel == resLabel
                    : resLabel == displayList.first;

                return GestureDetector(
                  onTap: () {
                    if (streams.isNotEmpty) {
                      final target = streams.firstWhere(
                        (s) => s.qualityLabel == resLabel,
                        orElse: () => streams.first,
                      );
                      controller.selectedStream.value = target;
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _kBlue.withValues(alpha: isDark ? 0.15 : 0.08)
                          : (isDark ? const Color(0xFF242B35) : Colors.grey.shade50),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? _kBlue : (isDark ? Colors.white12 : Colors.grey.shade200),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          resLabel,
                          style: TextStyle(
                            color: isSelected
                                ? _kBlue
                                : (isDark ? Colors.white70 : Colors.black87),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            fontSize: 13,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: isSelected ? _kBlue : (isDark ? Colors.white38 : Colors.grey.shade400),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDownloadNowButton(BuildContext context) {
    return Obx(() {
      final hasUrl = controller.urlController.value.isNotEmpty;
      final isFetching = controller.isFetching.value;
      final isDownloading = controller.isDownloading.value;

      return GestureDetector(
        onTap: (!hasUrl || isFetching || isDownloading)
            ? null
            : () async {
                final url = controller.urlController.value;
                if (controller.selectedMedia.value == null) {
                  await controller.fetchVideoInfo(url);
                }
                if (controller.selectedMedia.value != null && context.mounted) {
                  showDownloadingDialog(context, controller);
                  await controller.downloadVideo();
                  if (context.mounted && controller.downloadHistory.isNotEmpty) {
                    Get.back(); // dismiss progress dialog
                    showDownloadCompleteDialog(
                      context,
                      controller,
                      controller.downloadHistory.first,
                    );
                  }
                }
              },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: (!hasUrl && !isFetching)
                ? LinearGradient(
                    colors: [Colors.grey.shade700, Colors.grey.shade600],
                  )
                : AppUi.accentGradient(_kBlue),
            borderRadius: BorderRadius.circular(AppUi.radiusMd),
            boxShadow: [
              if (hasUrl)
                BoxShadow(
                  color: _kBlue.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isFetching || isDownloading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              else
                const Icon(Icons.file_download_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(
                isFetching
                    ? 'Fetching Link...'
                    : isDownloading
                        ? 'Downloading...'
                        : 'Download Now',
                style: openSansBold.copyWith(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildAdContainer(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFFFB300),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'Ad',
              style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Boost Your Productivity',
                  style: TextStyle(color: titleColor, fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  'Get more done, faster!',
                  style: TextStyle(color: subtitleColor, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _kBlue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _kBlue),
            ),
            child: const Text(
              'Learn More',
              style: TextStyle(color: _kBlue, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
