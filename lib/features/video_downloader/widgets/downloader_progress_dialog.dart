import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_ui.dart';
import '../../../core/style.dart';
import '../video_downloader_controller.dart';
import '../video_model.dart';

const _kBlue = AppUi.brandDeep; // Color(0xFF1565C0) - Toolmate Brand Blue

/// Shows real-time motion downloading dialog.
void showDownloadingDialog(BuildContext context, VideoDownloaderController controller) {
  Get.dialog(
    Dialog(
      backgroundColor: const Color(0xFF14141A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Obx(() {
          final progress = controller.downloadProgress.value;
          final percent = (progress * 100).toInt();

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Downloading...',
                style: openSansBold.copyWith(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 24),

              // ── Circular Motion Progress Ring ──────────────────────────────
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: CircularProgressIndicator(
                        value: progress > 0 ? progress : null,
                        strokeWidth: 10,
                        backgroundColor: Colors.white10,
                        valueColor: const AlwaysStoppedAnimation<Color>(_kBlue),
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.arrow_downward_rounded,
                          color: _kBlue,
                          size: 28,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$percent%',
                          style: openSansBold.copyWith(
                            color: Colors.white,
                            fontSize: 22,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'Downloading your media...',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              ),
              const SizedBox(height: 20),

              // Size Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.video_library_rounded, color: _kBlue, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'Video Size: ${(progress * 12.5).toStringAsFixed(1)} MB',
                      style: openSansSemiBold.copyWith(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Cancel Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: Colors.white24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Get.back();
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    ),
    barrierDismissible: false,
  );
}

/// Shows motion complete modal when media download succeeds.
void showDownloadCompleteDialog(BuildContext context, VideoDownloaderController controller, VideoModel completedMedia) {
  Get.dialog(
    Dialog(
      backgroundColor: const Color(0xFF14141A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Green Checkmark Motion Circle ─────────────────────────────────
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF00E676),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00E676).withValues(alpha: 0.4),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.black,
                size: 48,
              ),
            ),
            const SizedBox(height: 20),

            Text(
              'Download Complete!',
              style: openSansBold.copyWith(color: Colors.white, fontSize: 20),
            ),
            const SizedBox(height: 8),

            Text(
              'Your file has been saved in Photos Gallery.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
            ),
            const SizedBox(height: 24),

            // Open Action Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlue,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  shadowColor: _kBlue.withValues(alpha: 0.5),
                  elevation: 6,
                ),
                icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                label: Text(
                  'Open',
                  style: openSansBold.copyWith(color: Colors.white, fontSize: 15),
                ),
                onPressed: () {
                  Get.back();
                  controller.openMedia(completedMedia);
                },
              ),
            ),
            const SizedBox(height: 10),

            // Done Action Button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  Get.back();
                },
                child: Text(
                  'Done',
                  style: openSansSemiBold.copyWith(color: Colors.white54, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    barrierDismissible: true,
  );
}
