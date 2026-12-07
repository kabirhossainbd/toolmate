import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:toolmate/core/hive_bootstrap.dart';
import 'package:toolmate/core/settings/app_settings_controller.dart';
import 'package:toolmate/features/notification_history/notification_history_controller.dart';
import 'package:toolmate/features/notification_history/notification_history_screen.dart';
import 'package:toolmate/features/notification_history/notification_model.dart';
import 'package:toolmate/features/notification_history/notification_settings_screen.dart';

void main() {
  tearDown(Get.reset);

  testWidgets(
    'NotificationHistoryScreen fits 360px phone without AppBar overflow and switches By App / Timeline smoothly',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final tempDir = Directory.systemTemp.createTempSync('toolmate_notif_test_');
      Hive.init(tempDir.path);
      HiveBootstrap.ready = true;
      addTearDown(() async {
        HiveBootstrap.ready = false;
        await Hive.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final settings = Get.put(AppSettingsController(), permanent: true);
      final notifCtrl = Get.put(NotificationHistoryController(), permanent: true);
      final item = NotificationModel(
        id: 'n1',
        packageName: 'com.whatsapp',
        title: 'Ayesha',
        text: 'Meeting starts at 4 PM',
        timestamp: DateTime(2026, 12, 7, 15, 0),
        isRead: false,
      );
      notifCtrl.notifications.add(item);
      notifCtrl.filteredNotifications.add(item);
      notifCtrl.groupedNotifications['com.whatsapp'] = [item];
      notifCtrl.unreadByApp['com.whatsapp'] = 1;

      await tester.pumpWidget(
        const GetMaterialApp(home: NotificationHistoryScreen()),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('By App'), findsOneWidget);
      expect(find.text('Timeline'), findsOneWidget);
      expect(find.text('1'), findsNWidgets(2)); // Unread count pill + app badge
      expect(find.text('WhatsApp'), findsOneWidget);

      await tester.tap(find.text('Timeline'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(settings.groupNotifications.value, isFalse);
      expect(find.text('Ayesha'), findsOneWidget);
      expect(find.text('Meeting starts at 4 PM'), findsOneWidget);

      // Flush chained 3s box timeout + 2s permission check timers cleanly before teardown.
      await tester.pump(const Duration(seconds: 7));
      notifCtrl.onClose();
    },
  );

  testWidgets('NotificationSettingsScreen renders grouped sections cleanly on 360px phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    Get.put(AppSettingsController(), permanent: true);

    await tester.pumpWidget(
      const GetMaterialApp(home: NotificationSettingsScreen()),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Notification Settings'), findsOneWidget);
    expect(find.text('CAPTURE & GROUPING'), findsOneWidget);
    expect(find.text('STORAGE & RETENTION'), findsOneWidget);
    expect(find.text('Group Notifications'), findsOneWidget);
  });
}
