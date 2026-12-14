import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../../../core/app_ui.dart';
import '../../../core/style.dart';
import '../social_media_service.dart';
import '../video_downloader_controller.dart';
import '../widgets/downloader_motion_widgets.dart';
import '../widgets/downloader_progress_dialog.dart';
import '../widgets/media_thumbnail_view.dart';

const _kBlue = AppUi.brandDeep; // Color(0xFF1565C0)

class DownloaderHomeTab extends StatelessWidget {
  final VideoDownloaderController controller;

  const DownloaderHomeTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── App Banner Header ──────────────────────────────────────────────
          _buildAppHeader(context, isDark),
          const SizedBox(height: 14),

          // ── URL Input Container ───────────────────────────────────────────
          _buildUrlInputContainer(context, isDark),
          _buildInlineErrorBanner(context, isDark),
          const SizedBox(height: 12),

          // ── Supported Platforms ───────────────────────────────────────────
          _buildPlatformBadges(context, isDark),
          const SizedBox(height: 14),

          // ── Quick Downloader Tools Strip ──────────────────────────────────
          _buildDownloaderToolsStrip(context, isDark),
          const SizedBox(height: 14),

          // ── Custom Fetching Loader or Resolved Media Preview Card ─────────
          _buildPreviewOrLoaderSection(context, isDark),

          // ── Select Format Card (Video/Audio or Image) ────────────────────
          _buildFormatSelector(context, isDark),

          // ── Select Resolution / Quality List (hidden for images) ──────────
          _buildResolutionSelector(context, isDark),
          const SizedBox(height: 18),

          // ── Download Now Action Button ────────────────────────────────────
          _buildDownloadNowButton(context),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildInlineErrorBanner(BuildContext context, bool isDark) {
    return Obx(() {
      final msg = controller.errorMessage.value.trim();
      if (msg.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          decoration: BoxDecoration(
            color: Colors.redAccent.withValues(alpha: isDark ? 0.16 : 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.redAccent.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Colors.redAccent,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg,
                  style: openSansMedium.copyWith(
                    color: isDark ? Colors.red.shade200 : Colors.red.shade800,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Dismiss error',
                onPressed: controller.clearError,
                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.close_rounded,
                  color: isDark ? Colors.red.shade200 : Colors.red.shade700,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildAppHeader(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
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
                  'Download videos, reels, photos & MP3 fast',
                  style: TextStyle(color: subtitleColor, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUrlInputContainer(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade300;
    final textColor = isDark ? Colors.white : Colors.black87;
    final hintColor = isDark ? Colors.grey.shade500 : Colors.grey.shade400;

    return Obx(() {
      final hasUrl = controller.urlController.value.trim().isNotEmpty;
      final isFetching = controller.isFetching.value;

      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasUrl ? _kBlue.withValues(alpha: 0.55) : borderColor,
            width: hasUrl ? 1.4 : 1.0,
          ),
          boxShadow: [
            if (hasUrl)
              BoxShadow(
                color: _kBlue.withValues(alpha: isDark ? 0.16 : 0.09),
                blurRadius: 14,
                offset: const Offset(0, 4),
              )
            else if (!isDark)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: _kBlue.withValues(alpha: isDark ? 0.18 : 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.link_rounded, color: _kBlue, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller.textEditingController,
                onChanged: controller.onUrlChanged,
                style: TextStyle(color: textColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Paste your video, reel, or audio link...',
                  hintStyle: TextStyle(color: hintColor, fontSize: 13),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (hasUrl)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  Icons.close_rounded,
                  color: isDark ? Colors.white54 : Colors.grey.shade600,
                  size: 19,
                ),
                onPressed: () {
                  controller.textEditingController.clear();
                  controller.urlController.value = '';
                  controller.updatePlatformFromUrl('');
                  controller.clearPreview();
                },
              ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: isFetching
                  ? null
                  : () {
                      if (hasUrl) {
                        controller.fetchVideoInfo(controller.urlController.value);
                      } else {
                        controller.pasteFromClipboard();
                      }
                    },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  gradient: AppUi.accentGradient(_kBlue),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: AppUi.softGlow(_kBlue, opacity: 0.25),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Row(
                    key: ValueKey('${isFetching}_$hasUrl'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isFetching
                            ? Icons.hourglass_top_rounded
                            : (hasUrl
                                ? Icons.search_rounded
                                : Icons.content_paste_rounded),
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isFetching ? 'Wait...' : (hasUrl ? 'Fetch' : 'Paste'),
                        style: openSansBold.copyWith(
                          color: Colors.white,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPlatformBadges(BuildContext context, bool isDark) {
    final platforms = SocialMediaService.supportedPlatforms;
    return Obx(() {
      final selectedIndex = controller.detectedPlatformIndex.value;
      return SizedBox(
        height: 34,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: platforms.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final isSelected = i == selectedIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? _kBlue.withValues(alpha: isDark ? 0.25 : 0.12)
                    : (isDark ? const Color(0xFF1A1F27) : Colors.white),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? _kBlue
                      : (isDark ? Colors.white12 : Colors.grey.shade300),
                  width: isSelected ? 1.4 : 1.0,
                ),
              ),
              child: Center(
                child: Text(
                  platforms[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected
                        ? _kBlue
                        : (isDark ? Colors.white70 : Colors.black54),
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildDownloaderToolsStrip(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          _ToolActionTile(
            icon: Icons.paste_rounded,
            label: 'Paste',
            color: _kBlue,
            isDark: isDark,
            onTap: controller.pasteFromClipboard,
          ),
          _ToolActionTile(
            icon: Icons.playlist_add_check_rounded,
            label: 'Batch',
            color: AppUi.brandPurple,
            isDark: isDark,
            onTap: () => showBatchDownloadDialog(context, controller),
          ),
          _ToolActionTile(
            icon: Icons.audiotrack_rounded,
            label: 'MP3 Mode',
            color: AppUi.brandTeal,
            isDark: isDark,
            onTap: () {
              controller.selectFormat('audio');
              final url = controller.urlController.value.trim();
              if (url.isNotEmpty) {
                controller.fetchVideoInfo(url);
              }
            },
          ),
          _ToolActionTile(
            icon: Icons.public_rounded,
            label: 'Platforms',
            color: AppUi.brandOrange,
            isDark: isDark,
            onTap: () => showSupportedPlatformsDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewOrLoaderSection(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Obx(() {
      final isFetching = controller.isFetching.value;
      final media = controller.selectedMedia.value;
      final selectedStream = controller.selectedStream.value;
      final items = controller.resolvedItems;
      final hasUrl = controller.urlController.value.trim().isNotEmpty;
      final isAudio = controller.selectedFormat.value == 'audio';

      if (isFetching) {
        return RepaintBoundary(
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _kBlue.withValues(alpha: 0.4)),
            ),
            child: const Center(
              child: CustomAnimatedLoader(
                size: 64,
                icon: Icons.manage_search_rounded,
                label: 'Preparing live preview & streams...',
              ),
            ),
          ),
        );
      }

      if (media == null) {
        return GestureDetector(
          onTap: () {
            if (hasUrl) {
              controller.fetchVideoInfo(controller.urlController.value);
            } else {
              controller.pasteFromClipboard();
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: hasUrl
                    ? _kBlue.withValues(alpha: 0.45)
                    : (isDark ? Colors.white12 : Colors.grey.shade200),
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: AppUi.accentGradient(_kBlue),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: AppUi.softGlow(_kBlue, opacity: 0.25),
                  ),
                  child: Icon(
                    hasUrl
                        ? Icons.preview_rounded
                        : Icons.content_paste_go_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasUrl
                            ? 'Tap to Load Media Preview'
                            : '1-Tap Paste & Live Preview',
                        style: openSansBold.copyWith(
                          color: titleColor,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasUrl
                            ? 'Inspect thumbnail, formats & size before saving'
                            : 'Paste any video, reel, photo or audio link automatically',
                        style: TextStyle(color: subtitleColor, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: _kBlue,
                ),
              ],
            ),
          ),
        );
      }

      final isImage = media.isImageLike;
      final imageExt = isImage
          ? VideoDownloaderController.resolveMediaContainer(
              media: media,
              activeStream: selectedStream,
              isAudio: false,
              defaultAudioType: controller.defaultAudioType.value,
              downloadUrl: selectedStream?.url ?? media.downloadUrl,
            ).toUpperCase()
          : '';
      final activeQuality = isImage
          ? (media.kind == MediaKind.gif
              ? 'Animated GIF • $imageExt'
              : 'Original Image • $imageExt')
          : (isAudio
              ? '${controller.defaultAudioType.value.toUpperCase()} • ${controller.defaultAudioQuality.value}'
              : (selectedStream?.qualityLabel ?? controller.defaultQuality.value));
      final sizeBadge = selectedStream?.formattedSize ?? '';

      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _kBlue.withValues(alpha: 0.45), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: _kBlue.withValues(alpha: isDark ? 0.2 : 0.12),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero Visual Preview Banner ──────────────────────────────────
            SizedBox(
              height: 176,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MediaThumbnailView(
                    networkUrl: media.thumbnailUrl,
                    videoUrl: media.downloadUrl.isNotEmpty
                        ? media.downloadUrl
                        : (selectedStream?.url ?? ''),
                    isAudio: media.isAudio,
                    isImage: media.isImageLike,
                    maxWidth: 720,
                    fallback: _heroThumbFallback(media),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.black.withValues(alpha: 0.1),
                          Colors.black.withValues(alpha: 0.82),
                        ],
                      ),
                    ),
                  ),
                  if (!media.isImageLike)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white30),
                        ),
                        child: Icon(
                          isAudio || media.isAudio
                              ? Icons.audiotrack_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: Row(
                      children: [
                        _previewPill(media.platform, _kBlue),
                        const SizedBox(width: 6),
                        _previewPill(
                          media.kind.name.toUpperCase(),
                          AppUi.brandTeal,
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: controller.clearPreview,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          media.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: openSansBold.copyWith(
                            color: Colors.white,
                            fontSize: 14,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                sizeBadge.isNotEmpty
                                    ? '$activeQuality • $sizeBadge'
                                    : activeQuality,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _startDownloadFlow(context),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  gradient: AppUi.accentGradient(_kBlue),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: AppUi.softGlow(_kBlue, opacity: 0.4),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.download_rounded,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Save Now',
                                      style: openSansBold.copyWith(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (items.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${items.length} media items found — tap to preview:',
                      style: TextStyle(color: subtitleColor, fontSize: 11),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final item = items[i];
                          final active = item == media;
                          return GestureDetector(
                            onTap: () => controller.selectMedia(item),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? _kBlue
                                    : (isDark
                                        ? const Color(0xFF242B35)
                                        : Colors.grey.shade100),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: active ? _kBlue : borderColor,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  'Item ${i + 1}',
                                  style: TextStyle(
                                    color: active ? Colors.white : titleColor,
                                    fontSize: 11,
                                    fontWeight: active
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.05, end: 0);
    });
  }

  Widget _previewPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: openSansBold.copyWith(color: Colors.white, fontSize: 10),
      ),
    );
  }

  Widget _heroThumbFallback(ResolvedMedia media) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppUi.brandHero,
      ),
      child: Center(
        child: Icon(
          media.isAudio
              ? Icons.music_note_rounded
              : (media.isImageLike
                  ? Icons.image_rounded
                  : Icons.play_circle_fill_rounded),
          color: Colors.white.withValues(alpha: 0.9),
          size: 48,
        ),
      ),
    );
  }

  Widget _buildFormatSelector(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Obx(() {
        final media = controller.selectedMedia.value;
        final isImage = media?.isImageLike ?? false;
        final isVideo = controller.selectedFormat.value == 'video';
        final audioBadge = controller.defaultAudioType.value.toUpperCase();
        final imageExt = isImage
            ? VideoDownloaderController.resolveMediaContainer(
                media: media!,
                activeStream: controller.selectedStream.value,
                isAudio: false,
                defaultAudioType: controller.defaultAudioType.value,
                downloadUrl: media.downloadUrl,
              ).toUpperCase()
            : '';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Align(
                key: ValueKey('format_title_$isImage'),
                alignment: Alignment.centerLeft,
                child: Text(
                  isImage ? 'Selected Format' : 'Select Format',
                  style: openSansBold.copyWith(color: titleColor, fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: isImage
                  ? Column(
                      key: const ValueKey('image_format_only'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: _AnimatedFormatCard(
                            title: media!.kind == MediaKind.gif
                                ? 'Animated GIF'
                                : 'Image',
                            badge: imageExt,
                            icon: media.kind == MediaKind.gif
                                ? Icons.gif_box_rounded
                                : Icons.image_rounded,
                            isSelected: true,
                            isDark: isDark,
                            onTap: () {},
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Images save in original quality — video and audio formats are not used.',
                          style: openSansRegular.copyWith(
                            color: subColor,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      key: const ValueKey('video_audio_formats'),
                      children: [
                        Expanded(
                          child: _AnimatedFormatCard(
                            title: 'Video',
                            badge: 'MP4',
                            icon: Icons.play_arrow_rounded,
                            isSelected: isVideo,
                            isDark: isDark,
                            onTap: () => controller.selectFormat('video'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _AnimatedFormatCard(
                            title: 'Audio',
                            badge: audioBadge,
                            icon: Icons.audiotrack_rounded,
                            isSelected: !isVideo,
                            isDark: isDark,
                            onTap: () => controller.selectFormat('audio'),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildResolutionSelector(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;

    const defaultVideoResolutions = ['1080p HD', '720p', '480p', '360p'];
    const defaultAudioQualities = [
      (key: '320kbps', label: '320kbps (High Quality)'),
      (key: '192kbps', label: '192kbps (Standard)'),
      (key: '128kbps', label: '128kbps (Compact)'),
    ];

    return Obx(() {
      final media = controller.selectedMedia.value;
      if (media != null && media.isImageLike) {
        return const AnimatedSize(
          duration: Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: SizedBox(width: double.infinity, height: 0),
        );
      }

      final isAudioMode = controller.selectedFormat.value == 'audio';
      final selected = controller.selectedStream.value;
      final streams = media?.streams ?? [];
      final matchingStreams = isAudioMode
          ? streams.where((s) => s.isAudioOnly).toList()
          : streams.where((s) => !s.isAudioOnly).toList();

      final displayItems = matchingStreams.isNotEmpty
          ? matchingStreams
              .map((s) => (
                    key: s.qualityLabel,
                    label: s.qualityLabel,
                    sizeText: s.formattedSize,
                    stream: s as StreamOption?,
                  ))
              .toList()
          : (isAudioMode
              ? defaultAudioQualities
                  .map((q) => (
                        key: q.key,
                        label: q.label,
                        sizeText: '',
                        stream: null,
                      ))
                  .toList()
              : defaultVideoResolutions
                  .map((q) => (
                        key: q.split(' ').first,
                        label: q,
                        sizeText: '',
                        stream: null,
                      ))
                  .toList());

      final defaultQualityTag = controller.defaultQuality.value;
      final defaultAudioQualityTag = controller.defaultAudioQuality.value;
      final selectedAudioType = controller.defaultAudioType.value;

      return AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Align(
                key: ValueKey(isAudioMode),
                alignment: Alignment.centerLeft,
                child: Text(
                  isAudioMode
                      ? 'Select Audio Type & Quality'
                      : 'Select Resolution',
                  style: openSansBold.copyWith(color: titleColor, fontSize: 14),
                ),
              ),
            ),
            if (isAudioMode) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: VideoDownloaderController.audioTypeOptions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final type = VideoDownloaderController.audioTypeOptions[i];
                    final activeType = selectedAudioType == type;
                    return GestureDetector(
                      onTap: () => controller.setDefaultAudioType(type),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: activeType
                              ? _kBlue
                              : (isDark
                                  ? const Color(0xFF242B35)
                                  : Colors.grey.shade100),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: activeType
                                ? _kBlue
                                : (isDark
                                    ? Colors.white12
                                    : Colors.grey.shade300),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            type.toUpperCase(),
                            style: openSansBold.copyWith(
                              color: activeType
                                  ? Colors.white
                                  : (isDark ? Colors.white70 : Colors.black87),
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 12),
            ...displayItems.map((item) {
              final isSelected = item.stream != null
                  ? selected?.qualityLabel == item.label
                  : (isAudioMode
                      ? item.key == defaultAudioQualityTag
                      : item.label.contains(defaultQualityTag));

              return GestureDetector(
                onTap: () {
                  if (item.stream != null) {
                    controller.selectedStream.value = item.stream;
                  } else if (isAudioMode) {
                    controller.setDefaultAudioQuality(item.key);
                  } else {
                    controller.setDefaultQuality(item.key);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _kBlue.withValues(alpha: isDark ? 0.18 : 0.09)
                        : (isDark
                            ? const Color(0xFF242B35)
                            : Colors.grey.shade50),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? _kBlue
                          : (isDark ? Colors.white12 : Colors.grey.shade200),
                      width: isSelected ? 1.4 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.label,
                          style: TextStyle(
                            color: isSelected
                                ? _kBlue
                                : (isDark ? Colors.white70 : Colors.black87),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (item.sizeText.isNotEmpty) ...[
                        Text(
                          item.sizeText,
                          style: TextStyle(
                            color: isDark
                                ? Colors.white54
                                : Colors.grey.shade600,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          key: ValueKey(isSelected),
                          color: isSelected
                              ? _kBlue
                              : (isDark
                                  ? Colors.white38
                                  : Colors.grey.shade400),
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
    });
  }

  Future<void> _startDownloadFlow(BuildContext context) async {
    final url = controller.urlController.value;
    if (controller.selectedMedia.value == null) {
      await controller.fetchVideoInfo(url);
    }
    if (controller.selectedMedia.value != null && context.mounted) {
      showDownloadingDialog(context, controller);
      final completed = await controller.downloadVideo();
      if (Get.isDialogOpen ?? false) {
        Get.back(); // dismiss progress dialog cleanly
      }
      if (completed != null && context.mounted) {
        showDownloadCompleteDialog(context, controller, completed);
      }
    }
  }

  Widget _buildDownloadNowButton(BuildContext context) {
    return Obx(() {
      final hasUrl = controller.urlController.value.trim().isNotEmpty;
      final isFetching = controller.isFetching.value;
      final isDownloading = controller.isDownloading.value;
      final media = controller.selectedMedia.value;
      final isImage = media?.isImageLike ?? false;
      final isGif = media?.kind == MediaKind.gif;
      final isAudio = !isImage && controller.selectedFormat.value == 'audio';

      return GestureDetector(
        onTap: (!hasUrl || isFetching || isDownloading)
            ? null
            : () => _startDownloadFlow(context),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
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
                const CustomAnimatedLoader(
                  size: 24,
                  color: Colors.white,
                  icon: Icons.bolt_rounded,
                )
              else
                Icon(
                  isImage
                      ? (isGif ? Icons.gif_box_rounded : Icons.image_rounded)
                      : (isAudio
                          ? Icons.audiotrack_rounded
                          : Icons.file_download_rounded),
                  color: Colors.white,
                  size: 22,
                ),
              const SizedBox(width: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  isFetching
                      ? 'Fetching Link...'
                      : isDownloading
                          ? 'Downloading...'
                          : (isImage
                              ? (isGif ? 'Download GIF' : 'Download Image')
                              : (isAudio ? 'Download Audio' : 'Download Now')),
                  key: ValueKey('${isFetching}_${isDownloading}_${isImage}_${isGif}_$isAudio'),
                  style: openSansBold.copyWith(color: Colors.white, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _AnimatedFormatCard extends StatelessWidget {
  final String title;
  final String badge;
  final IconData icon;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _AnimatedFormatCard({
    required this.title,
    required this.badge,
    required this.icon,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: isSelected ? 1.0 : 0.97,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            color: isSelected
                ? _kBlue.withValues(alpha: isDark ? 0.22 : 0.1)
                : (isDark ? const Color(0xFF242B35) : Colors.grey.shade100),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? _kBlue
                  : (isDark ? Colors.white12 : Colors.grey.shade300),
              width: isSelected ? 1.5 : 1,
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
                child: Icon(icon, color: Colors.white, size: 15),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: openSansSemiBold.copyWith(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _kBlue
                      : (isDark ? Colors.white12 : Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : (isDark ? Colors.white70 : Colors.black54),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;
  final VoidCallback onTap;

  const _ToolActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: openSansSemiBold.copyWith(
                    fontSize: 11,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
