import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:toolmate/features/video_downloader/tabs/downloader_downloads_tab.dart';
import 'package:toolmate/features/video_downloader/video_downloader_controller.dart';
import 'package:toolmate/features/video_downloader/video_model.dart';

void main() {
  tearDown(Get.reset);

  testWidgets(
    'DownloaderDownloadsTab switches All, Videos, Audio, Images smoothly even on rapid non-adjacent taps',
    (tester) async {
      final controller = VideoDownloaderController();
      controller.downloadHistory.addAll([
        VideoModel(
          url: 'https://example.com/v1',
          title: 'Sample Clip',
          thumbnailUrl: '',
          savePath: '/tmp/nonexistent_clip.mp4',
          downloadDate: DateTime.now(),
          mediaType: 'video',
          platform: 'YouTube',
        ),
        VideoModel(
          url: 'https://example.com/a1',
          title: 'Sample Audio',
          thumbnailUrl: '',
          savePath: '/tmp/nonexistent_song.mp3',
          downloadDate: DateTime.now(),
          mediaType: 'audio',
          platform: 'SoundCloud',
        ),
        VideoModel(
          url: 'https://example.com/i1',
          title: 'Sample Photo',
          thumbnailUrl: '',
          savePath: '/tmp/nonexistent_photo.jpg',
          downloadDate: DateTime.now(),
          mediaType: 'image',
          platform: 'Pinterest',
        ),
      ]);

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: DownloaderDownloadsTab(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Rapid non-adjacent taps: All -> Images -> Audio -> Videos -> All
      await tester.tap(find.text('Images (1)'));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.text('Audio (1)'));
      await tester.pumpAndSettle();

      expect(controller.selectedFilter.value, 'Audio');
      expect(find.text('Sample Audio'), findsOneWidget);

      await tester.tap(find.text('Videos (1)'));
      await tester.pumpAndSettle();

      expect(controller.selectedFilter.value, 'Videos');
      expect(find.text('Sample Clip'), findsOneWidget);

      await tester.tap(find.text('All (3)'));
      await tester.pumpAndSettle();

      expect(controller.selectedFilter.value, 'All');

      controller.onClose();
    },
  );
}
