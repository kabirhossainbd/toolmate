import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../video_downloader/social_media_service.dart';

class QrHistoryEntry {
  final String value;
  final String kind;
  final DateTime scannedAt;

  const QrHistoryEntry({
    required this.value,
    required this.kind,
    required this.scannedAt,
  });
}

class QrScannerController extends GetxController {
  static const _appChannel = MethodChannel('toolmate/app_info');

  final lastResult = ''.obs;
  final torchOn = false.obs;
  final activeTab = 0.obs; // 0: Scan, 1: Generate
  final RxList<QrHistoryEntry> history = <QrHistoryEntry>[].obs;

  // Generator state
  final generateInput = 'https://toolmate.app'.obs;
  final generateMode = 0.obs; // 0: Text/URL, 1: Wi-Fi
  final wifiSsid = ''.obs;
  final wifiPassword = ''.obs;
  final wifiSecurity = 'WPA'.obs;

  String get effectiveGeneratePayload {
    if (generateMode.value == 1) {
      final ssid = wifiSsid.value.trim();
      if (ssid.isEmpty) return '';
      final sec = wifiSecurity.value;
      final pass = wifiPassword.value;
      return 'WIFI:T:$sec;S:$ssid;P:$pass;;';
    }
    return generateInput.value.trim();
  }

  static String classifyPayload(String raw) {
    final trimmed = raw.trim();
    final lower = trimmed.toLowerCase();
    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.')) {
      return SocialMediaService.isSupportedMediaUrl(trimmed)
          ? 'Media URL'
          : 'URL';
    }
    if (lower.startsWith('wifi:')) return 'Wi-Fi';
    if (lower.startsWith('mailto:') ||
        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      return 'Email';
    }
    if (lower.startsWith('tel:') ||
        RegExp(r'^\+?[\d\-\s]{7,18}$').hasMatch(trimmed)) {
      return 'Phone';
    }
    return 'Text';
  }

  static bool isWebUrl(String raw) {
    final uri = Uri.tryParse(raw.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.');
  }

  Future<void> openInBrowserOrApp([String? rawTarget]) async {
    final raw = (rawTarget ?? lastResult.value).trim();
    if (raw.isEmpty) return;

    final kind = classifyPayload(raw);
    String targetUrl;
    if (isWebUrl(raw)) {
      targetUrl = raw;
    } else if (kind == 'Email') {
      targetUrl = raw.toLowerCase().startsWith('mailto:') ? raw : 'mailto:$raw';
    } else if (kind == 'Phone') {
      targetUrl = raw.toLowerCase().startsWith('tel:')
          ? raw
          : 'tel:${raw.replaceAll(' ', '')}';
    } else {
      targetUrl = 'https://www.google.com/search?q=${Uri.encodeComponent(raw)}';
    }

    try {
      final launched = await _appChannel.invokeMethod<bool>(
        'openUrl',
        {'url': targetUrl},
      );
      if (launched == true) return;
    } catch (_) {}

    await Clipboard.setData(ClipboardData(text: raw));
    Get.snackbar(
      'Copied',
      'Copied link to clipboard',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  static ({String ssid, String password, String security})? parseWifiPayload(
    String raw,
  ) {
    if (!raw.toLowerCase().startsWith('wifi:')) return null;
    final body = raw.substring(5);
    String extract(String key) {
      final match = RegExp('$key:([^;]*)').firstMatch(body);
      return match?.group(1) ?? '';
    }

    final ssid = extract('S');
    if (ssid.isEmpty) return null;
    return (
      ssid: ssid,
      password: extract('P'),
      security: extract('T').isEmpty ? 'WPA' : extract('T'),
    );
  }

  void handleScan(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return;
    if (value == lastResult.value) return;
    lastResult.value = value;
    _recordHistory(value);
  }

  void setManualResult(String text) {
    final value = text.trim();
    lastResult.value = value;
  }

  void _recordHistory(String value) {
    history.removeWhere((e) => e.value == value);
    history.insert(
      0,
      QrHistoryEntry(
        value: value,
        kind: classifyPayload(value),
        scannedAt: DateTime.now(),
      ),
    );
    if (history.length > 20) {
      history.removeRange(20, history.length);
    }
  }

  Future<void> copyResult([String? customText]) async {
    final text = (customText ?? lastResult.value).trim();
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    Get.snackbar(
      'Copied',
      'QR content copied to clipboard',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> shareResult() async {
    final text = lastResult.value;
    if (text.isEmpty) return;
    await SharePlus.instance.share(ShareParams(text: text));
  }

  void clearResult() => lastResult.value = '';

  void clearHistory() => history.clear();

  void toggleTorch() => torchOn.value = !torchOn.value;
}
