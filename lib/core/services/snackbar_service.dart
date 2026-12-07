import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app_ui.dart';
import '../constants/app_constants.dart';
import '../style.dart';

/// Thin wrappers around [Get.snackbar] for consistent animated feedback.
class SnackbarService {
  SnackbarService._();

  static void success(String title, {String? message}) {
    _show(
      title,
      message: message,
      color: AppUi.brandEmerald,
      icon: Icons.check_circle_rounded,
    );
  }

  static void error(String title, {String? message}) {
    _show(
      title,
      message: message,
      color: AppUi.brandCoral,
      icon: Icons.error_rounded,
    );
  }

  static void info(String title, {String? message}) {
    _show(
      title,
      message: message,
      color: AppUi.brandDeep,
      icon: Icons.info_rounded,
    );
  }

  static void _show(
    String title, {
    String? message,
    required Color color,
    required IconData icon,
  }) {
    Get.snackbar(
      title,
      message ?? '',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Color.lerp(color, Colors.black, 0.18),
      colorText: Colors.white,
      titleText: Text(
        title,
        style: openSansBold.copyWith(color: Colors.white, fontSize: 13.5),
      ),
      messageText: (message == null || message.isEmpty)
          ? const SizedBox.shrink()
          : Text(
              message,
              style: openSansRegular.copyWith(
                color: Colors.white.withValues(alpha: 0.92),
                fontSize: 12.5,
              ),
            ),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: AppUi.radiusMd,
      duration: AppConstants.snackbarDuration,
      animationDuration: const Duration(milliseconds: 280),
      forwardAnimationCurve: Curves.easeOutBack,
      boxShadows: AppUi.softGlow(color, opacity: 0.28),
      icon: Container(
        margin: const EdgeInsets.only(left: 6),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}
