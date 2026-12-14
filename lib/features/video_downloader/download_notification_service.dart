import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'video_model.dart';

/// Serializable payload attached to completion notifications so tapping
/// "Play" or the notification body opens the exact downloaded file.
class DownloadNotificationPayload {
  final String savePath;
  final String title;
  final String url;
  final String thumbnailUrl;
  final String mediaType;
  final String platform;

  const DownloadNotificationPayload({
    required this.savePath,
    required this.title,
    required this.url,
    required this.thumbnailUrl,
    required this.mediaType,
    required this.platform,
  });

  factory DownloadNotificationPayload.fromVideoModel(VideoModel model) {
    return DownloadNotificationPayload(
      savePath: model.savePath,
      title: model.title,
      url: model.url,
      thumbnailUrl: model.thumbnailUrl,
      mediaType: model.mediaType,
      platform: model.platform,
    );
  }

  VideoModel toVideoModel() {
    return VideoModel(
      url: url,
      title: title,
      thumbnailUrl: thumbnailUrl,
      savePath: savePath,
      downloadDate: DateTime.now(),
      mediaType: mediaType,
      platform: platform,
    );
  }

  String encode() => jsonEncode({
        'savePath': savePath,
        'title': title,
        'url': url,
        'thumbnailUrl': thumbnailUrl,
        'mediaType': mediaType,
        'platform': platform,
      });

  static DownloadNotificationPayload? tryDecode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final savePath = (decoded['savePath'] ?? '').toString();
      if (savePath.isEmpty) return null;
      return DownloadNotificationPayload(
        savePath: savePath,
        title: (decoded['title'] ?? 'Downloaded Media').toString(),
        url: (decoded['url'] ?? '').toString(),
        thumbnailUrl: (decoded['thumbnailUrl'] ?? '').toString(),
        mediaType: (decoded['mediaType'] ?? 'video').toString(),
        platform: (decoded['platform'] ?? 'Social').toString(),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Bridges Flutter UI & [VideoDownloaderController] with the native Android
/// [DownloadKeepAliveService] so downloads continue even if the app is swiped
/// from Recents, with native Pause / Resume / Cancel / Play notification controls.
class DownloadNotificationService {
  DownloadNotificationService._();

  static final DownloadNotificationService instance =
      DownloadNotificationService._();

  static const String actionPause = 'pause';
  static const String actionResume = 'resume';
  static const String actionCancel = 'cancel';
  static const String actionPlay = 'play';

  static const MethodChannel _channel =
      MethodChannel('toolmate/download_service');

  bool _initialized = false;
  DownloadNotificationPayload? _pendingLaunchPayload;
  bool _pendingOpenDownloader = false;

  void Function(Map<String, dynamic> state)? onNativeStateChanged;
  void Function(DownloadNotificationPayload payload)? onOpenCompletedMedia;
  void Function()? onOpenDownloaderScreen;

  bool get hasPendingLaunch =>
      _pendingLaunchPayload != null || _pendingOpenDownloader;

  Future<void> ensureInitialized() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    if (!Platform.isAndroid) return;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onDownloadState') {
        final raw = call.arguments;
        if (raw is Map) {
          onNativeStateChanged?.call(Map<String, dynamic>.from(raw));
        }
      } else if (call.method == 'onPlayNotificationTapped') {
        final payload = DownloadNotificationPayload.tryDecode(
          call.arguments?.toString(),
        );
        if (payload != null) {
          if (onOpenCompletedMedia != null) {
            onOpenCompletedMedia!(payload);
          } else {
            _pendingLaunchPayload = payload;
          }
        }
      } else if (call.method == 'onProgressNotificationTapped') {
        if (onOpenDownloaderScreen != null) {
          onOpenDownloaderScreen!();
        } else {
          _pendingOpenDownloader = true;
        }
      }
    });

    try {
      final initialPayload =
          await _channel.invokeMethod<String>('getInitialPlayPayload');
      final decoded = DownloadNotificationPayload.tryDecode(initialPayload);
      if (decoded != null) {
        _pendingLaunchPayload = decoded;
        await _channel.invokeMethod<bool>('clearPlayPayload');
      }
      final tappedProgress = await _channel.invokeMethod<bool>(
        'consumeProgressNotificationTap',
      );
      if (tappedProgress == true) {
        _pendingOpenDownloader = true;
      }
    } catch (e) {
      debugPrint('DownloadNotificationService init notice: $e');
    }
  }

  /// Dispatches any notification launch payload captured before the UI/controller
  /// finished booting.
  void consumePendingLaunch() {
    final pending = _pendingLaunchPayload;
    if (pending != null && onOpenCompletedMedia != null) {
      _pendingLaunchPayload = null;
      onOpenCompletedMedia!(pending);
      return;
    }
    if (_pendingOpenDownloader && onOpenDownloaderScreen != null) {
      _pendingOpenDownloader = false;
      onOpenDownloaderScreen!();
    }
  }

  Future<bool> startNativeDownload({
    required String url,
    required String savePath,
    String? musicCopyPath,
    required String title,
    required String sourceUrl,
    required String thumbnailUrl,
    required String mediaType,
    required String platform,
    required Map<String, String> headers,
    required bool isImage,
    required bool isAudio,
    required int totalBytes,
  }) async {
    if (!Platform.isAndroid) return false;
    await ensureInitialized();
    try {
      final ok = await _channel.invokeMethod<bool>('startDownload', {
        'url': url,
        'savePath': savePath,
        'musicCopyPath': musicCopyPath,
        'title': title,
        'sourceUrl': sourceUrl,
        'thumbnailUrl': thumbnailUrl,
        'mediaType': mediaType,
        'platform': platform,
        'headersJson': jsonEncode(headers),
        'isImage': isImage,
        'isAudio': isAudio,
        'totalBytes': totalBytes,
      });
      return ok == true;
    } catch (e) {
      debugPrint('startNativeDownload notice: $e');
      return false;
    }
  }

  Future<void> pauseNativeDownload() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('pauseDownload');
    } catch (_) {}
  }

  Future<void> resumeNativeDownload() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('resumeDownload');
    } catch (_) {}
  }

  Future<void> cancelNativeDownload() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('cancelDownload');
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> getNativeDownloadState() async {
    if (!Platform.isAndroid) return null;
    try {
      final raw = await _channel.invokeMethod<dynamic>('getDownloadState');
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
    } catch (_) {}
    return null;
  }

  Future<List<DownloadNotificationPayload>> consumePendingCompleted() async {
    if (!Platform.isAndroid) return const [];
    try {
      final rawList =
          await _channel.invokeMethod<List<dynamic>>('consumePendingCompleted');
      if (rawList == null || rawList.isEmpty) return const [];
      return rawList
          .map((e) => DownloadNotificationPayload.tryDecode(e?.toString()))
          .whereType<DownloadNotificationPayload>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> acquireFetchWakeLock() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('acquireFetchWakeLock');
    } catch (_) {}
  }

  Future<void> releaseFetchWakeLock() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('releaseFetchWakeLock');
    } catch (_) {}
  }
}
