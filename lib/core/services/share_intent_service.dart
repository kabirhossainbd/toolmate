import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../features/video_downloader/video_downloader_controller.dart';
import '../../routes/app_routes.dart';

/// Handles incoming share intents when the app is opened from a share menu.
class ShareIntentService {
  static const MethodChannel _channel = MethodChannel('toolmate/share_intent');

  static bool _isInitialized = false;

  /// Initializes listening for share intents.
  static void init() {
    if (_isInitialized) return;
    _isInitialized = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedUrlReceived') {
        final sharedUrl = call.arguments?.toString();
        if (sharedUrl != null && sharedUrl.isNotEmpty) {
          _handleSharedUrl(sharedUrl);
        }
      }
    });

    // Check if app was opened via initial share intent
    checkInitialSharedUrl();
  }

  /// Checks if the app was launched with a shared URL.
  static Future<void> checkInitialSharedUrl() async {
    try {
      final String? initialUrl = await _channel.invokeMethod<String>('getInitialSharedUrl');
      if (initialUrl != null && initialUrl.isNotEmpty) {
        await _channel.invokeMethod('clearSharedUrl');
        // Give UI a frame to settle before opening options
        Future.delayed(const Duration(milliseconds: 300), () {
          _handleSharedUrl(initialUrl);
        });
      }
    } catch (e) {
      debugPrint('ShareIntentService error: $e');
    }
  }

  /// Displays choice between Direct 720p Download or Open App with full Quality selection.
  static void _handleSharedUrl(String url) {
    debugPrint('Shared URL received: $url');

    // Ensure VideoDownloaderController is registered
    if (!Get.isRegistered<VideoDownloaderController>()) {
      Get.put(VideoDownloaderController(), permanent: true);
    }

    final controller = Get.find<VideoDownloaderController>();

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xFF1E1E1E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1565C0).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.share_rounded, color: Color(0xFF1565C0)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shared Link Detected',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Choose how you want to download this media',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Option 1: Direct 720p Download
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFF1565C0)),
              ),
              tileColor: const Color(0xFF1565C0).withValues(alpha: 0.15),
              leading: const Icon(Icons.bolt_rounded, color: Color(0xFF1565C0), size: 28),
              title: const Text(
                '⚡ Direct Download (720p HD)',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: const Text(
                'Quickly download video in 720p HD without opening settings',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              onTap: () {
                Get.back();
                controller.downloadDirect720p(url);
              },
            ),
            const SizedBox(height: 12),

            // Option 2: Open App & Select Quality
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Colors.white24),
              ),
              tileColor: const Color(0xFF2C2C2E),
              leading: const Icon(Icons.tune_rounded, color: Colors.white70, size: 28),
              title: const Text(
                '📱 Open App & Select Quality',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: const Text(
                'Choose 480p, 720p, 1080p, 2K, 4K or Audio MP3 inside app',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              onTap: () {
                Get.back();
                if (Get.currentRoute != Routes.videoDownloader) {
                  Get.toNamed(Routes.videoDownloader);
                }
                controller.handleSharedUrl(url);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
      isDismissible: true,
      enableDrag: true,
    );
  }
}
