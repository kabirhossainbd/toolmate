import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:toolmate/features/file_vault/vault_controller.dart';
import 'package:toolmate/features/image_tools/image_tools_controller.dart';
import 'package:toolmate/features/image_tools/image_tools_screen.dart';
import 'package:toolmate/features/pdf_tools/pdf_tools_controller.dart';
import 'package:toolmate/features/qr_scanner/qr_scanner_controller.dart';
import 'package:toolmate/features/video_downloader/social_media_service.dart';
import 'package:toolmate/features/video_frame_studio/video_frame_studio_controller.dart';

void main() {
  tearDown(Get.reset);

  group('QrScannerController', () {
    test('classifies general URL, Media URL, Wi-Fi, Email, Phone and Text payloads', () {
      expect(
        QrScannerController.classifyPayload('https://votalio.com/live/225474'),
        'URL',
      );
      expect(
        SocialMediaService.isSupportedMediaUrl('https://votalio.com/live/225474'),
        isFalse,
      );
      expect(
        QrScannerController.classifyPayload('https://www.youtube.com/watch?v=abc'),
        'Media URL',
      );
      expect(
        QrScannerController.classifyPayload('https://cdn.example.com/photo.jpg'),
        'Media URL',
      );
      expect(
        QrScannerController.classifyPayload('WIFI:T:WPA;S:HomeNet;P:secret123;;'),
        'Wi-Fi',
      );
      expect(
        QrScannerController.classifyPayload('mailto:hello@example.com'),
        'Email',
      );
      expect(
        QrScannerController.classifyPayload('hello@example.com'),
        'Email',
      );
      expect(QrScannerController.classifyPayload('tel:+8801700000000'), 'Phone');
      expect(QrScannerController.classifyPayload('Just some plain text'), 'Text');
    });

    test('parses Wi-Fi credentials and generates Wi-Fi QR strings', () {
      final parsed = QrScannerController.parseWifiPayload(
        'WIFI:T:WPA;S:Office5G;P:pass#99;;',
      );
      expect(parsed, isNotNull);
      expect(parsed!.ssid, 'Office5G');
      expect(parsed.password, 'pass#99');
      expect(parsed.security, 'WPA');

      final c = QrScannerController();
      c.generateMode.value = 1;
      c.wifiSsid.value = 'CafeWiFi';
      c.wifiPassword.value = 'coffee12';
      c.wifiSecurity.value = 'WPA';
      expect(c.effectiveGeneratePayload, 'WIFI:T:WPA;S:CafeWiFi;P:coffee12;;');
    });

    test('deduplicates scan history entries and stores newest first', () {
      final c = QrScannerController();
      c.handleScan('https://a.com');
      c.handleScan('Hello');
      c.handleScan('https://a.com');
      expect(c.history.length, 2);
      expect(c.history.first.value, 'https://a.com');
      expect(c.history.first.kind, 'URL');
    });
  });

  group('ImageToolsController transforms', () {
    test('rotates, toggles flip/grayscale and resets cleanly', () {
      final c = ImageToolsController();
      c.rotateRight();
      c.rotateRight();
      c.toggleFlip();
      c.toggleGrayscale();
      c.maxWidth.value = 1280;
      c.outputFormat.value = ImageOutputFormat.png;

      expect(c.rotationQuarterTurns.value, 2);
      expect(c.flipHorizontal.value, isTrue);
      expect(c.grayscale.value, isTrue);

      c.resetTransforms();
      expect(c.rotationQuarterTurns.value, 0);
      expect(c.flipHorizontal.value, isFalse);
      expect(c.grayscale.value, isFalse);
      expect(c.maxWidth.value, 0);
      expect(c.outputFormat.value, ImageOutputFormat.jpg);
    });
  });

  group('PdfToolsController page management', () {
    test('reorders pages left and right cleanly', () {
      final c = PdfToolsController();
      c.images.addAll([
        File('/tmp/p1.jpg'),
        File('/tmp/p2.jpg'),
        File('/tmp/p3.jpg'),
      ]);

      c.moveImageLeft(2);
      expect(c.images.map((f) => f.path).toList(), [
        '/tmp/p1.jpg',
        '/tmp/p3.jpg',
        '/tmp/p2.jpg',
      ]);

      c.moveImageRight(0);
      expect(c.images.map((f) => f.path).toList(), [
        '/tmp/p3.jpg',
        '/tmp/p1.jpg',
        '/tmp/p2.jpg',
      ]);
    });
  });

  group('VideoFrameStudioController formatting', () {
    test('formats sizes cleanly', () {
      final c = VideoFrameStudioController();
      expect(c.formatSize(0), '—');
      expect(c.formatSize(512000), '500.0 KB');
      expect(c.formatSize(5 * 1024 * 1024), '5.0 MB');
    });
  });

  group('VaultController media helpers', () {
    test('detects image & video files and strips timestamp prefixes', () {
      final v = VaultController();
      expect(v.isImageFile('/tmp/1700000_photo.jpg'), isTrue);
      expect(v.isImageFile('/tmp/1700000_pic.WEBP'), isTrue);
      expect(v.isImageFile('/tmp/1700000_clip.mp4'), isFalse);
      expect(v.isVideoFile('/tmp/1700000_clip.mp4'), isTrue);
      expect(v.isVideoFile('/tmp/1700000_clip.mkv'), isTrue);
      expect(v.displayTitle('1733552000000_my_photo.jpg'), 'my_photo.jpg');
    });
  });

  testWidgets(
    'ImageToolsScreen renders two-line quality presets cleanly on 360px phone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final c = Get.put(ImageToolsController());
      c.originalFile.value = File('/tmp/nonexistent_preview.jpg');

      await tester.pumpWidget(
        const GetMaterialApp(home: ImageToolsScreen()),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('85%'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
      expect(find.text('70%'), findsNWidgets(2));
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('45%'), findsOneWidget);
      expect(find.text('Small'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      expect(find.text('Tiny'), findsOneWidget);
    },
  );
}
