import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:toolmate/features/video_downloader/social_media_service.dart';
import 'package:toolmate/features/video_downloader/tabs/downloader_home_tab.dart';
import 'package:toolmate/features/video_downloader/video_downloader_controller.dart';

void main() {
  tearDown(Get.reset);

  testWidgets(
    'DownloaderHomeTab hides video/audio format & resolution options for image media',
    (tester) async {
      final controller = VideoDownloaderController();
      controller.urlController.value = 'https://pin.it/example';
      controller.selectMedia(
        ResolvedMedia(
          sourceUrl: 'https://pin.it/example',
          downloadUrl: 'https://i.pinimg.com/originals/aa/bb/cc/pin.jpg',
          title: 'Pinterest Sample',
          thumbnailUrl: '',
          filename: 'pinterest_sample.jpg',
          kind: MediaKind.image,
          platform: 'Pinterest',
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: DownloaderHomeTab(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selected Format'), findsOneWidget);
      expect(find.text('Image'), findsOneWidget);
      expect(find.text('JPG'), findsOneWidget);
      expect(find.text('Original Image • JPG'), findsOneWidget);
      expect(find.text('Download Image'), findsOneWidget);

      expect(find.text('Select Resolution'), findsNothing);
      expect(find.text('Select Audio Type & Quality'), findsNothing);
      expect(find.text('MP4'), findsNothing);
      expect(find.text('Download Audio'), findsNothing);

      // Clearing preview restores standard Video / Audio format selector.
      controller.clearPreview();
      controller.urlController.value = '';
      await tester.pumpAndSettle();

      expect(find.text('Select Format'), findsOneWidget);
      expect(find.text('Video'), findsOneWidget);
      expect(find.text('Audio'), findsOneWidget);
      expect(find.text('Select Resolution'), findsOneWidget);

      controller.onClose();
    },
  );
}
