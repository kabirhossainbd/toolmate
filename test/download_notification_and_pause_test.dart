import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:toolmate/features/video_downloader/download_notification_service.dart';
import 'package:toolmate/features/video_downloader/social_media_service.dart';
import 'package:toolmate/features/video_downloader/video_downloader_controller.dart';
import 'package:toolmate/features/video_downloader/video_model.dart';
import 'package:toolmate/features/video_downloader/video_downloader_screen.dart';
import 'package:toolmate/features/video_downloader/tabs/downloader_home_tab.dart';
import 'package:toolmate/features/video_downloader/widgets/downloader_progress_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    Get.reset();
  });

  group('DownloadNotificationPayload', () {
    test('roundtrips VideoModel fields via encode and tryDecode', () {
      final model = VideoModel(
        url: 'https://example.com/watch?v=123',
        title: 'Sample Clip [1080p]',
        thumbnailUrl: 'https://example.com/thumb.jpg',
        savePath: '/storage/emulated/0/Download/Toolmate/sample.mp4',
        downloadDate: DateTime(2026, 12, 13),
        mediaType: 'video',
        platform: 'YouTube',
      );

      final encoded = DownloadNotificationPayload.fromVideoModel(model).encode();
      final decoded = DownloadNotificationPayload.tryDecode(encoded);

      expect(decoded, isNotNull);
      expect(decoded!.savePath, model.savePath);
      expect(decoded.title, model.title);
      expect(decoded.url, model.url);
      expect(decoded.thumbnailUrl, model.thumbnailUrl);
      expect(decoded.mediaType, 'video');
      expect(decoded.platform, 'YouTube');
      expect(decoded.toVideoModel().savePath, model.savePath);
    });

    test('returns null for empty or malformed payloads', () {
      expect(DownloadNotificationPayload.tryDecode(null), isNull);
      expect(DownloadNotificationPayload.tryDecode(''), isNull);
      expect(DownloadNotificationPayload.tryDecode('{bad json'), isNull);
      expect(DownloadNotificationPayload.tryDecode('{"title":"NoPath"}'), isNull);
    });
  });

  group('VideoDownloaderController.parseContentRangeTotal', () {
    test('extracts total bytes from valid Content-Range header', () {
      expect(
        VideoDownloaderController.parseContentRangeTotal('bytes 1024-4095/8192'),
        8192,
      );
      expect(
        VideoDownloaderController.parseContentRangeTotal('bytes 0-0/1'),
        1,
      );
    });

    test('returns null for unknown or invalid Content-Range header', () {
      expect(
        VideoDownloaderController.parseContentRangeTotal('bytes 0-1023/*'),
        isNull,
      );
      expect(VideoDownloaderController.parseContentRangeTotal(null), isNull);
      expect(VideoDownloaderController.parseContentRangeTotal('invalid'), isNull);
    });
  });

  group('Pause / Resume / Cancel state & dialog UI', () {
    testWidgets('showDownloadingDialog toggles Pause and Resume cleanly',
        (tester) async {
      final controller = VideoDownloaderController();
      controller.isNotificationsEnabled.value = false;
      controller.selectedMedia.value = ResolvedMedia(
        title: 'Test Clip',
        thumbnailUrl: '',
        downloadUrl: 'https://example.com/video.mp4',
        filename: 'test.mp4',
        platform: 'Direct',
        sourceUrl: 'https://example.com/video.mp4',
        kind: MediaKind.video,
      );
      controller.isDownloading.value = true;
      controller.downloadProgress.value = 0.42;
      controller.downloadReceivedBytes.value = 420 * 1024;
      controller.downloadTotalBytes.value = 1000 * 1024;
      controller.downloadStatusText.value = 'Downloading 1080p...';

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDownloadingDialog(context, controller),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Continue in Background'), findsOneWidget);

      await tester.tap(find.text('Pause'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(controller.isPaused.value, isTrue);
      expect(controller.isDownloading.value, isFalse);
      expect(controller.downloadStatusText.value, 'Paused');
      expect(find.text('Download Paused'), findsOneWidget);
      expect(find.text('Resume'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(controller.isPaused.value, isFalse);
      expect(controller.isDownloading.value, isFalse);
      expect(controller.downloadStatusText.value, 'Cancelled');
    });

    testWidgets(
        'ActiveDownloadBanner shows in-app Pause, Resume, and Cancel controls',
        (tester) async {
      final controller = VideoDownloaderController();
      controller.activeDownloadTitle.value = 'Background Clip';
      controller.isDownloading.value = true;
      controller.downloadProgress.value = 0.55;
      controller.downloadReceivedBytes.value = 550 * 1024;
      controller.downloadTotalBytes.value = 1000 * 1024;

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: ActiveDownloadBanner(controller: controller),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Background Clip'), findsOneWidget);
      expect(find.text('55% • 550 KB / 1000 KB'), findsOneWidget);
      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, closeTo(0.55, 0.001));
      expect(find.byTooltip('Pause'), findsOneWidget);
      expect(find.byTooltip('Cancel'), findsOneWidget);

      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();

      expect(controller.isPaused.value, isTrue);
      expect(find.byTooltip('Resume'), findsOneWidget);

      await tester.tap(find.byTooltip('Cancel'));
      await tester.pump();

      expect(controller.isPaused.value, isFalse);
      expect(controller.isDownloading.value, isFalse);
      expect(find.text('Background Clip'), findsNothing);
    });
  });

  group('SocialMediaService.raceResolvers', () {
    test('returns first successful resolver without waiting on slow failures',
        () async {
      final slowFail = Future<MediaResolveResult?>.delayed(
        const Duration(seconds: 3),
        () => const MediaResolveResult(items: [], error: 'slow error'),
      );
      final fastFail = Future<MediaResolveResult?>.delayed(
        const Duration(milliseconds: 5),
        () => const MediaResolveResult(items: [], error: 'fast error'),
      );
      final fastWin = Future<MediaResolveResult?>.delayed(
        const Duration(milliseconds: 25),
        () => MediaResolveResult(
          items: [
            ResolvedMedia(
              sourceUrl: 'https://example.com/p/1',
              downloadUrl: 'https://cdn.example.com/v.mp4',
              title: 'Winner',
              thumbnailUrl: '',
              filename: 'v.mp4',
              kind: MediaKind.video,
              platform: 'Instagram',
            ),
          ],
        ),
      );

      final sw = Stopwatch()..start();
      final result = await SocialMediaService.raceResolvers([
        slowFail,
        fastFail,
        fastWin,
      ]);
      sw.stop();

      expect(result, isNotNull);
      expect(result!.isSuccess, isTrue);
      expect(result.items.first.title, 'Winner');
      expect(sw.elapsedMilliseconds, lessThan(1000));
    });
  });

  group('DownloaderHomeTab inline error banner', () {
    testWidgets('shows error below URL input and clears on cross tap',
        (tester) async {
      final controller = VideoDownloaderController();
      controller.errorMessage.value =
          'Failed to fetch YouTube video. Try another link.';

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: DownloaderHomeTab(controller: controller),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Failed to fetch YouTube video. Try another link.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Dismiss error'), findsOneWidget);

      await tester.tap(find.byTooltip('Dismiss error'));
      await tester.pump();

      expect(controller.errorMessage.value, isEmpty);
      expect(
        find.text('Failed to fetch YouTube video. Try another link.'),
        findsNothing,
      );
    });
  });
}
