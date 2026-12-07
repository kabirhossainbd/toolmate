import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:toolmate/core/features/feature_catalog.dart';
import 'package:toolmate/core/settings/app_translations.dart';
import 'package:toolmate/core/widgets/app_motion.dart';
import 'package:toolmate/features/home/home_controller.dart';
import 'package:toolmate/features/home/home_screen.dart';

void main() {
  tearDown(Get.reset);

  test('FeatureCatalog includes essentials, utilities and media_docs features', () {
    expect(FeatureCatalog.categories, ['essentials', 'utilities', 'media_docs']);
    expect(FeatureCatalog.all.length, 11);
    expect(FeatureCatalog.byId('qrScanner')?.route, '/qr-scanner');
    expect(FeatureCatalog.byId('imageTools')?.route, '/image-tools');
    expect(FeatureCatalog.byId('pdfTools')?.route, '/pdf-tools');
    expect(FeatureCatalog.byId('videoFrameStudio')?.route, '/video-frame-studio');
    expect(FeatureCatalog.byId('fileVault')?.route, '/file-vault');
  });

  test('HomeController filters tools by category and search query', () {
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en', 'US');

    final home = HomeController();
    expect(home.visibleCategories.length, 3);

    home.setCategory('media_docs');
    expect(home.visibleCategories, ['media_docs']);

    home.setCategory('all');
    home.searchQuery.value = 'pdf';
    expect(home.visibleCategories, ['media_docs']);
    expect(home.filteredFeaturesFor('media_docs').single.id, 'pdfTools');
  });

  testWidgets(
    'AppLiquidCircularProgress, AppOrbitalLoader, and AppConfirmDialog render cleanly',
    (tester) async {
      bool? confirmed;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  const AppLiquidCircularProgress(
                    progress: 0.72,
                    size: 120,
                    color: Colors.blue,
                    subtitle: 'Used',
                    darkBackground: false,
                  ),
                  const AppOrbitalLoader(
                    label: 'Optimizing...',
                  ),
                  AppScaleTap(
                    onTap: () async {
                      confirmed = await AppConfirmDialog.show(
                        context,
                        title: 'Clean Cache',
                        message: 'Remove temporary files?',
                        icon: Icons.cleaning_services_rounded,
                        confirmLabel: 'Clean Now',
                      );
                    },
                    child: const Text('Open Confirm'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Used'), findsOneWidget);
      expect(find.text('Optimizing...'), findsOneWidget);

      await tester.tap(find.text('Open Confirm'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Clean Cache'), findsOneWidget);
      expect(find.text('Clean Now'), findsOneWidget);

      await tester.tap(find.text('Clean Now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(confirmed, isTrue);
    },
  );

  testWidgets(
    'HomeScreen switches to Home tab first and shows animated exit dialog on Back',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('toolmate_home_test_');
      Hive.init(tempDir.path);
      addTearDown(() async {
        await Hive.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      Get.addTranslations(AppTranslations().keys);
      Get.locale = const Locale('en', 'US');
      final home = Get.put(HomeController(), permanent: true);
      home.changeTab(2);

      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          home: const HomeScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      // Back from tab 2 returns smoothly to Home tab (0) without showing exit dialog yet.
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 300));
      expect(home.currentNavIndex.value, 0);
      expect(find.text('Exit Toolmate?'), findsNothing);

      // Back on Home tab (0) opens animated Exit confirmation dialog.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Exit Toolmate?'), findsOneWidget);
      expect(find.text('Stay'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);

      await tester.tap(find.text('Stay'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Exit Toolmate?'), findsNothing);
    },
  );
}
