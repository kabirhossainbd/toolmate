import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/app_ui.dart';
import '../../../core/style.dart';
import '../social_media_service.dart';
import '../video_downloader_controller.dart';
import '../video_model.dart';
import 'downloader_motion_widgets.dart';
import 'media_thumbnail_view.dart';

const _kBlue = AppUi.brandDeep; // Color(0xFF1565C0) - Toolmate Brand Blue

/// Shows real-time custom animated downloading dialog with circular + linear motion progress.
void showDownloadingDialog(
  BuildContext context,
  VideoDownloaderController controller,
) {
  Get.dialog(
    AnimatedDialogShell(
      child: Obx(() {
        final progress = controller.downloadProgress.value;
        final received = controller.downloadReceivedBytes.value;
        final total = controller.downloadTotalBytes.value;
        final speed = controller.downloadSpeedMBps.value;
        final statusText = controller.downloadStatusText.value;
        final isPaused = controller.isPaused.value;
        final media = controller.selectedMedia.value;
        final isImage = media?.isImageLike ?? false;
        final isGif = media?.kind == MediaKind.gif;
        final isAudio = !isImage && controller.selectedFormat.value == 'audio';

        final sizeLabel = total > 0
            ? '${controller.formatBytes(received)} / ${controller.formatBytes(total)}'
            : controller.formatBytes(received);
        final speedLabel = isPaused
            ? 'Paused'
            : (speed > 0.05 ? '${speed.toStringAsFixed(1)} MB/s' : '');

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isPaused
                      ? Icons.pause_circle_outline_rounded
                      : (isImage
                          ? (isGif ? Icons.gif_box_rounded : Icons.image_rounded)
                          : (isAudio
                              ? Icons.audiotrack_rounded
                              : Icons.downloading_rounded)),
                  color: isPaused ? Colors.amber.shade700 : _kBlue,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  isPaused
                      ? 'Download Paused'
                      : (isImage
                          ? (isGif ? 'Downloading GIF' : 'Downloading Image')
                          : (isAudio ? 'Downloading Audio' : 'Downloading Media')),
                  style: openSansBold.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // ── Custom Circular Motion Progress Ring ──────────────────────────
            MotionCircularProgress(
              progress: progress,
              color: isPaused ? Colors.amber.shade700 : _kBlue,
              icon: isPaused
                  ? Icons.pause_rounded
                  : (isImage
                      ? (isGif ? Icons.gif_box_rounded : Icons.image_rounded)
                      : (isAudio
                          ? Icons.music_note_rounded
                          : Icons.arrow_downward_rounded)),
              subtitle: speedLabel.isNotEmpty ? speedLabel : 'Active',
            ),
            const SizedBox(height: 20),

            // ── Smooth Shimmering Linear Progress Bar ─────────────────────────
            MotionProgressBar(
              progress: progress,
              indeterminate: !isPaused && total <= 0,
              color: isPaused ? Colors.amber.shade700 : _kBlue,
              height: 8,
              icon: isPaused ? Icons.pause_rounded : Icons.bolt_rounded,
              leadingText: statusText,
              trailingText: sizeLabel,
            ),
            const SizedBox(height: 20),

            // Pause/Resume + Cancel Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(
                        color: (isPaused ? Colors.green : _kBlue)
                            .withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      if (isPaused) {
                        controller.resumeDownload();
                      } else {
                        controller.pauseDownload();
                      }
                    },
                    icon: Icon(
                      isPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                      color: isPaused ? Colors.green : _kBlue,
                      size: 18,
                    ),
                    label: Text(
                      isPaused ? 'Resume' : 'Pause',
                      style: openSansSemiBold.copyWith(
                        color: isPaused ? Colors.green : _kBlue,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(
                        color: Colors.redAccent.withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      controller.cancelDownload();
                      if (Get.isDialogOpen ?? false) {
                        Get.back();
                      }
                    },
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.redAccent,
                      size: 18,
                    ),
                    label: Text(
                      'Cancel',
                      style: openSansSemiBold.copyWith(
                        color: Colors.redAccent,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () {
                if (Get.isDialogOpen ?? false) {
                  Get.back();
                }
              },
              child: Text(
                'Continue in Background',
                style: openSansMedium.copyWith(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white60
                      : Colors.black54,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        );
      }),
    ),
    barrierDismissible: false,
  );
}

/// Shows animated completion modal when media download succeeds.
void showDownloadCompleteDialog(
  BuildContext context,
  VideoDownloaderController controller,
  VideoModel completedMedia,
) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final titleColor = isDark ? Colors.white : Colors.black87;
  final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
  final cardBg = isDark
      ? Colors.white.withValues(alpha: 0.05)
      : const Color(0xFFF3F6FB);
  final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;

  final isAudio = completedMedia.mediaType == 'audio' ||
      completedMedia.savePath.endsWith('.m4a') ||
      completedMedia.savePath.endsWith('.mp3') ||
      completedMedia.savePath.endsWith('.opus') ||
      completedMedia.savePath.endsWith('.wav');
  final isImg = completedMedia.isImage;

  final primaryLabel = isAudio
      ? 'Play Audio'
      : (isImg ? 'View Photo' : 'Play Video');
  final primaryIcon = isAudio
      ? Icons.headphones_rounded
      : (isImg ? Icons.image_rounded : Icons.play_arrow_rounded);

  final savedMsg = controller.saveToGallery.value
      ? 'Saved to Photos Gallery & Downloads'
      : 'Saved to ToolMate Downloads';
  final kindTag = isAudio ? 'AUDIO' : (isImg ? 'PHOTO' : 'VIDEO');

  Get.dialog(
    AnimatedDialogShell(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Pulsing Success Badge ─────────────────────────────────────────
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 94,
                height: 94,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF00E676).withValues(alpha: 0.14),
                ),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scale(
                    begin: const Offset(0.92, 0.92),
                    end: const Offset(1.06, 1.06),
                    duration: 1200.ms,
                    curve: Curves.easeInOut,
                  ),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00E676), Color(0xFF00C853)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00E676).withValues(alpha: 0.42),
                      blurRadius: 22,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.black,
                  size: 42,
                ),
              )
                  .animate()
                  .scale(
                    begin: const Offset(0.45, 0.45),
                    end: const Offset(1.0, 1.0),
                    duration: 460.ms,
                    curve: Curves.elasticOut,
                  )
                  .fadeIn(duration: 220.ms),
            ],
          ),
          const SizedBox(height: 14),

          Text(
            'Download Complete!',
            textAlign: TextAlign.center,
            style: openSansExtraBold.copyWith(color: titleColor, fontSize: 19),
          )
              .animate(delay: 60.ms)
              .fadeIn(duration: 240.ms)
              .slideY(begin: 0.12, end: 0, curve: Curves.easeOutCubic),
          const SizedBox(height: 4),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                size: 13,
                color: Color(0xFF00C853),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  savedMsg,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: subtitleColor, fontSize: 12),
                ),
              ),
            ],
          ).animate(delay: 90.ms).fadeIn(duration: 240.ms),
          const SizedBox(height: 16),

          // ── Saved Media Summary Card ──────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: isAudio
                      ? Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: AppUi.accentGradient(_kBlue),
                          ),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        )
                      : MediaThumbnailView(
                          networkUrl: completedMedia.thumbnailUrl,
                          videoUrl: completedMedia.url,
                          localPath: completedMedia.savePath,
                          isImage: isImg,
                          width: 52,
                          height: 52,
                          maxWidth: 160,
                          fallback: Container(
                            decoration: BoxDecoration(
                              gradient: AppUi.accentGradient(_kBlue),
                            ),
                            child: Icon(
                              isImg
                                  ? Icons.image_rounded
                                  : Icons.play_circle_fill_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        completedMedia.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: openSansSemiBold.copyWith(
                          color: titleColor,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _kBlue.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              kindTag,
                              style: openSansBold.copyWith(
                                color: _kBlue,
                                fontSize: 9.5,
                              ),
                            ),
                          ),
                          if (completedMedia.platform.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                completedMedia.platform,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: subtitleColor,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 6),
                          Obx(() {
                            final sz = controller
                                .getFileSize(completedMedia.savePath);
                            if (sz == '-- MB') return const SizedBox.shrink();
                            return Text(
                              '• $sz',
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 11,
                              ),
                            );
                          }),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
              .animate(delay: 120.ms)
              .fadeIn(duration: 260.ms)
              .slideY(begin: 0.1, end: 0, curve: Curves.easeOutCubic),
          const SizedBox(height: 18),

          // ── Full-Width Primary Action Button ──────────────────────────────
          GestureDetector(
            onTap: () {
              Get.back();
              controller.openMedia(completedMedia);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: AppUi.accentGradient(_kBlue),
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppUi.softGlow(_kBlue, opacity: 0.35),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(primaryIcon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    primaryLabel,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: openSansBold.copyWith(
                      color: Colors.white,
                      fontSize: 14.5,
                    ),
                  ),
                ],
              ),
            ),
          )
              .animate(delay: 160.ms)
              .fadeIn(duration: 240.ms)
              .slideY(begin: 0.1, end: 0, curve: Curves.easeOutCubic),
          const SizedBox(height: 10),

          // ── Equal 50/50 Share & Done Row ──────────────────────────────────
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    side: BorderSide(color: borderColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(Icons.share_rounded, color: titleColor, size: 17),
                  label: Text(
                    'Share',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: openSansSemiBold.copyWith(
                      color: titleColor,
                      fontSize: 13,
                    ),
                  ),
                  onPressed: () {
                    Get.back();
                    controller.shareVideo(completedMedia);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : const Color(0xFFF1F4F9),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    Icons.done_all_rounded,
                    color: subtitleColor,
                    size: 17,
                  ),
                  label: Text(
                    'Done',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: openSansSemiBold.copyWith(
                      color: titleColor,
                      fontSize: 13,
                    ),
                  ),
                  onPressed: () => Get.back(),
                ),
              ),
            ],
          ).animate(delay: 200.ms).fadeIn(duration: 240.ms),
        ],
      ),
    ),
    transitionDuration: const Duration(milliseconds: 140),
    barrierDismissible: true,
  );
}

/// Animated confirmation dialog for clearing download history.
void showClearHistoryDialog(BuildContext context, VoidCallback onConfirm) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final titleColor = isDark ? Colors.white : Colors.black87;
  final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

  Get.dialog(
    AnimatedDialogShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.redAccent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.delete_sweep_rounded,
              color: Colors.redAccent,
              size: 32,
            ),
          ).animate().scale(duration: 300.ms, curve: Curves.easeOutBack),
          const SizedBox(height: 14),
          Text(
            'Clear All Downloads?',
            style: openSansBold.copyWith(color: titleColor, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            'This will remove all downloaded items and saved media files from your history.',
            textAlign: TextAlign.center,
            style: TextStyle(color: subtitleColor, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(
                      color: isDark ? Colors.white24 : Colors.grey.shade300,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Get.back(),
                  child: Text(
                    'Cancel',
                    style: openSansSemiBold.copyWith(color: titleColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Get.back();
                    onConfirm();
                  },
                  child: Text(
                    'Clear All',
                    style: openSansBold.copyWith(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Animated Batch / Multi-Link Queue Downloader Dialog.
void showBatchDownloadDialog(
  BuildContext context,
  VideoDownloaderController controller,
) {
  final batchController = TextEditingController();
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final titleColor = isDark ? Colors.white : Colors.black87;
  final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

  Get.dialog(
    AnimatedDialogShell(
      child: Obx(() {
        final running = controller.isBatchDownloading.value;
        final current = controller.batchCurrentIndex.value;
        final total = controller.batchTotalCount.value;
        final progress = total > 0 ? current / total : 0.0;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: AppUi.accentGradient(_kBlue),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.playlist_add_check_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batch Link Queue',
                        style: openSansBold.copyWith(
                          color: titleColor,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Paste multiple URLs (one per line)',
                        style: TextStyle(color: subtitleColor, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                if (!running)
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: subtitleColor),
                    onPressed: () => Get.back(),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            if (running) ...[
              const SizedBox(height: 8),
              Center(
                child: CustomAnimatedLoader(
                  size: 68,
                  icon: Icons.bolt_rounded,
                  label: 'Processing link $current of $total...',
                ),
              ),
              const SizedBox(height: 18),
              MotionProgressBar(
                progress: progress,
                icon: Icons.queue_rounded,
                leadingText: 'Queue Progress',
                trailingText: '$current / $total',
              ),
              const SizedBox(height: 16),
            ] else ...[
              TextField(
                controller: batchController,
                maxLines: 5,
                style: TextStyle(color: titleColor, fontSize: 12.5),
                decoration: InputDecoration(
                  hintText:
                      'https://youtube.com/...\nhttps://instagram.com/...\nhttps://tiktok.com/...',
                  hintStyle: TextStyle(
                    color: isDark ? Colors.white30 : Colors.grey.shade400,
                    fontSize: 12,
                  ),
                  filled: true,
                  fillColor: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      side: BorderSide(
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      final data =
                          await Clipboard.getData(Clipboard.kTextPlain);
                      if (data?.text != null && data!.text!.isNotEmpty) {
                        final prev = batchController.text.trim();
                        batchController.text = prev.isEmpty
                            ? data.text!
                            : '$prev\n${data.text!}';
                      }
                    },
                    icon: const Icon(Icons.content_paste_rounded, size: 16),
                    label: const Text('Paste', style: TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kBlue,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final lines = batchController.text.split('\n');
                        await controller.downloadBatch(lines);
                        if (Get.isDialogOpen ?? false) {
                          Get.back();
                        }
                      },
                      icon: const Icon(
                        Icons.download_for_offline_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: Text(
                        'Start Queue',
                        style: openSansBold.copyWith(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      }),
    ),
    barrierDismissible: false,
  );
}

/// Animated dialog listing all supported platforms and quick tips.
void showSupportedPlatformsDialog(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final titleColor = isDark ? Colors.white : Colors.black87;
  final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
  final platforms = [
    ...SocialMediaService.supportedPlatforms,
    'LinkedIn',
    'SoundCloud',
    'Direct MP4/Image',
  ];

  Get.dialog(
    AnimatedDialogShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _kBlue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.public_rounded, color: _kBlue, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Supported Platforms',
                  style: openSansBold.copyWith(color: titleColor, fontSize: 17),
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: subtitleColor),
                onPressed: () => Get.back(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Paste public video, reel, photo, or audio links from any of these platforms:',
            style: TextStyle(color: subtitleColor, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(platforms.length, (i) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _kBlue.withValues(alpha: isDark ? 0.18 : 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _kBlue.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  platforms[i],
                  style: openSansSemiBold.copyWith(
                    color: isDark ? Colors.white : _kBlue,
                    fontSize: 11.5,
                  ),
                ),
              )
                  .animate(delay: (i * 25).ms)
                  .fadeIn(duration: 200.ms)
                  .scale(begin: const Offset(0.9, 0.9), duration: 200.ms);
            }),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _kBlue,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Get.back(),
              child: Text(
                'Got It',
                style: openSansBold.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Animated Media Details & Quick Actions dialog for downloaded items.
void showMediaDetailsDialog(
  BuildContext context,
  VideoDownloaderController controller,
  VideoModel media,
) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final titleColor = isDark ? Colors.white : Colors.black87;
  final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
  final dateStr = DateFormat('MMM d, y • h:mm a').format(media.downloadDate);

  Get.dialog(
    AnimatedDialogShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _kBlue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: _kBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Media Details',
                  style: openSansBold.copyWith(color: titleColor, fontSize: 17),
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: subtitleColor),
                onPressed: () => Get.back(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            media.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: openSansSemiBold.copyWith(color: titleColor, fontSize: 14),
          ),
          const SizedBox(height: 12),
          _detailRow('Platform', media.platform.isEmpty ? 'Web' : media.platform, titleColor, subtitleColor),
          _detailRow('Type', media.mediaType.toUpperCase(), titleColor, subtitleColor),
          _detailRow('Size', controller.getFileSize(media.savePath), titleColor, subtitleColor),
          _detailRow('Downloaded', dateStr, titleColor, subtitleColor),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    side: BorderSide(
                      color: isDark ? Colors.white24 : Colors.grey.shade300,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    controller.copyLink(media);
                    Get.back();
                  },
                  icon: Icon(Icons.link_rounded, color: titleColor, size: 17),
                  label: Text(
                    'Copy URL',
                    style: openSansSemiBold.copyWith(
                      color: titleColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kBlue,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Get.back();
                    controller.openMedia(media);
                  },
                  icon: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: Text(
                    'Open',
                    style: openSansBold.copyWith(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _detailRow(
  String label,
  String value,
  Color titleColor,
  Color subtitleColor,
) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: TextStyle(color: subtitleColor, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: openSansSemiBold.copyWith(color: titleColor, fontSize: 12.5),
          ),
        ),
      ],
    ),
  );
}
