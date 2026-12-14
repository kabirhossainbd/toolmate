import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart' as dio;
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:share_plus/share_plus.dart';
import 'video_model.dart';
import 'video_player_screen.dart';
import 'audio_player_screen.dart';
import 'image_viewer_screen.dart';
import 'social_media_service.dart';
import 'download_notification_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:storage_space/storage_space.dart';
import '../../core/app_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/hive_bootstrap.dart';
import '../../core/style.dart';
import '../../routes/app_routes.dart';
import 'widgets/downloader_motion_widgets.dart';

class VideoDownloaderController extends GetxController
    with WidgetsBindingObserver {
  /// Current Tab Navigation Index (0: Links/Home, 1: Downloads, 2: Music).
  final currentTab = 0.obs;

  /// Selected Download Format ('video' MP4 vs 'audio' MP3).
  final selectedFormat = 'video'.obs;

  /// Selected Downloads Category Filter ('All', 'Videos', 'Audio', 'Images').
  final selectedFilter = 'All'.obs;

  /// Downloads Search Query
  final downloadsSearchQuery = ''.obs;

  /// Music Search Query
  final musicSearchQuery = ''.obs;

  static const _prefNotifs = 'dl_notifications';
  static const _prefAutoDownload = 'dl_auto_download';
  static const _prefSaveToGallery = 'dl_save_to_gallery';
  static const _prefDefaultFormat = 'dl_default_format';
  static const _prefDefaultQuality = 'dl_default_quality';
  static const _prefDefaultAudioQuality = 'dl_default_audio_quality';
  static const _prefDefaultAudioType = 'dl_default_audio_type';

  static const qualityOptions = ['1080p', '720p', '480p', '360p'];
  static const audioQualityOptions = ['320kbps', '192kbps', '128kbps'];
  static const audioTypeOptions = ['mp3', 'm4a', 'opus', 'wav'];

  /// Settings Toggles & Persisted Downloader Preferences
  final isNotificationsEnabled = true.obs;
  final isAutoDownloadEnabled = false.obs;
  final saveToGallery = true.obs;
  final defaultFormat = 'video'.obs;
  final defaultQuality = '1080p'.obs;
  final defaultAudioQuality = '320kbps'.obs;
  final defaultAudioType = 'mp3'.obs;
  final isDarkMode = true.obs;

  /// Storage Space Gauge Stats
  final storageUsedMB = 0.0.obs;
  final storageTotalGB = 128.0.obs;
  final storagePercent = 0.0.obs;

  /// Cache Size Stat
  final cacheSizeMB = 0.0.obs;

  final urlController = ''.obs;
  final textEditingController = TextEditingController();
  Timer? _autoFetchDebounce;
  String _lastResolvedUrl = '';

  /// All media items found for the pasted link (multi-image posts, etc.).
  final RxList<ResolvedMedia> resolvedItems = <ResolvedMedia>[].obs;

  /// Currently selected item for save preview.
  final Rxn<ResolvedMedia> selectedMedia = Rxn<ResolvedMedia>();

  /// Currently selected stream quality (e.g. 1080p, 720p, MP3 audio).
  final Rxn<StreamOption> selectedStream = Rxn<StreamOption>();

  final isFetching = false.obs;
  final isDownloading = false.obs;
  final isPaused = false.obs;
  final downloadProgress = 0.0.obs;
  final downloadReceivedBytes = 0.obs;
  final downloadTotalBytes = 0.obs;
  final downloadSpeedMBps = 0.0.obs;
  final downloadStatusText = 'Connecting...'.obs;
  final activeDownloadTitle = ''.obs;
  final errorMessage = ''.obs;
  dio.CancelToken? _downloadCancelToken;
  bool _pauseRequested = false;
  bool _usingNativeDownload = false;
  Completer<Map<String, dynamic>?>? _nativeDownloadCompleter;

  ResolvedMedia? _activeMedia;
  StreamOption? _activeStream;
  String? _activeDownloadUrl;
  String? _activeSavePath;
  String? _activeSaveDir;
  String? _activeBaseName;
  int? _activeStamp;
  String? _activeFileName;
  bool _activeIsAudio = false;
  bool _activeIsImage = false;
  bool _activeOpenOnComplete = false;

  /// Batch download state
  final isBatchDownloading = false.obs;
  final batchCurrentIndex = 0.obs;
  final batchTotalCount = 0.obs;
  final batchSuccessCount = 0.obs;

  Box<VideoModel>? historyBox;
  final RxList<VideoModel> downloadHistory = <VideoModel>[].obs;

  final _social = SocialMediaService();

  /// Kept for UI compatibility with older preview cards.
  final Rx<VideoModel?> currentVideo = Rx<VideoModel?>(null);

  List<String> get supportedPlatforms => SocialMediaService.supportedPlatforms;

  /// Index into [supportedPlatforms] for the URL in the input field (-1 = none).
  final detectedPlatformIndex = (-1).obs;

  void updatePlatformFromUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      detectedPlatformIndex.value = -1;
      return;
    }
    final platform = _social.detectPlatform(trimmed);
    detectedPlatformIndex.value = supportedPlatforms.indexOf(platform);
  }

  /// Handles incoming shared URL from Android Share Intent.
  void handleSharedUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    textEditingController.text = trimmed;
    urlController.value = trimmed;
    updatePlatformFromUrl(trimmed);
    fetchVideoInfo(trimmed);
  }

  /// Directly downloads a video URL in 720p HD quality when triggered from Share menu.
  Future<void> downloadDirect720p(String url) async {
    final parsedUri = Uri.tryParse(url.trim());
    if (url.trim().isEmpty || parsedUri == null || !parsedUri.hasScheme) {
      Get.snackbar('Error', 'Please enter a valid URL');
      return;
    }

    Get.snackbar('Quick Download', 'Fetching 720p video info...',
        duration: const Duration(seconds: 2));

    try {
      final result = await _social.resolve(
        url.trim(),
        videoQuality: '720',
      );
      if (!result.isSuccess || result.items.isEmpty) {
        Get.snackbar('Error', result.error ?? 'Failed to fetch media');
        return;
      }

      final media = result.items.first;
      selectMedia(media);

      // Find 720p stream if available, otherwise pick best video stream
      StreamOption? stream720p;
      if (media.streams.isNotEmpty) {
        stream720p = media.streams.firstWhere(
          (s) => !s.isAudioOnly && s.qualityLabel.contains('720'),
          orElse: () => media.streams.firstWhere(
            (s) => !s.isAudioOnly,
            orElse: () => media.streams.first,
          ),
        );
      }

      await downloadVideo(customStream: stream720p, openOnComplete: true);
    } catch (e) {
      Get.snackbar('Error', 'Failed to complete quick download.');
    }
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    if (HiveBootstrap.ready) {
      reloadPreferences();
      loadHistoryOnBoot();
    }
    // Delay disk/platform storage scans and notification channel setup so
    // initial /home render never blocks the Android UI thread.
    Future<void>.delayed(const Duration(milliseconds: 1000), () {
      if (isClosed) return;
      unawaited(_initDownloadNotifications());
      calculateStorageUsage();
      calculateCacheSize();
    });
  }

  Future<void> _initDownloadNotifications() async {
    final service = DownloadNotificationService.instance;
    service.onNativeStateChanged = _handleNativeDownloadState;
    service.onOpenCompletedMedia = _openMediaFromNotification;
    service.onOpenDownloaderScreen = _openDownloaderFromNotification;
    await service.ensureInitialized();
    await _syncFromNativeService();
    service.consumePendingLaunch();
  }

  void _openDownloaderFromNotification() {
    unawaited(_syncFromNativeService());
    if (Get.key.currentState == null) return;
    if (Get.currentRoute != Routes.videoDownloader) {
      Get.toNamed(Routes.videoDownloader);
    }
  }

  Future<void> _syncFromNativeService() async {
    if (!Platform.isAndroid) return;
    final service = DownloadNotificationService.instance;

    // Import any downloads that completed while the app was closed/swiped away.
    final pendingCompleted = await service.consumePendingCompleted();
    if (pendingCompleted.isNotEmpty) {
      await _importNativeCompleted(pendingCompleted);
    }

    // Restore live progress UI if a download is currently running or paused.
    final activeState = await service.getNativeDownloadState();
    if (activeState != null) {
      _usingNativeDownload = true;
      _handleNativeDownloadState(activeState);
    }
  }

  Future<void> _importNativeCompleted(
    List<DownloadNotificationPayload> items,
  ) async {
    final box = await _getHistoryBox();
    if (box == null) return;
    var addedAny = false;
    for (final item in items) {
      final alreadySaved = box.values.any((v) => v.savePath == item.savePath);
      if (!alreadySaved) {
        await box.add(item.toVideoModel());
        addedAny = true;
      }
    }
    if (addedAny) {
      await _loadHistory();
      unawaited(calculateStorageUsage());
      unawaited(calculateCacheSize());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !isClosed) {
      unawaited(_syncFromNativeService());
    }
  }

  void _handleNativeDownloadState(Map<String, dynamic> state) {
    final status = (state['status'] ?? '').toString();
    final received = (state['received'] as num?)?.toInt() ?? 0;
    final total = (state['total'] as num?)?.toInt() ?? 0;
    final speed = (state['speedMBps'] as num?)?.toDouble() ?? 0.0;
    final statusText = (state['statusText'] ?? '').toString();
    final title = (state['title'] ?? '').toString();
    if (title.isNotEmpty) {
      activeDownloadTitle.value = title;
    }

    downloadReceivedBytes.value = received;
    if (total > 0) {
      downloadTotalBytes.value = total;
      downloadProgress.value = (received / total).clamp(0.0, 1.0);
    }
    downloadSpeedMBps.value = speed;
    if (statusText.isNotEmpty) {
      downloadStatusText.value = statusText;
    }

    if (status == 'downloading') {
      isDownloading.value = true;
      isPaused.value = false;
    } else if (status == 'paused') {
      isDownloading.value = false;
      isPaused.value = true;
    } else if (status == 'completed' || status == 'cancelled' || status == 'error') {
      isDownloading.value = false;
      isPaused.value = false;
      _usingNativeDownload = false;
      final completer = _nativeDownloadCompleter;
      if (completer != null && !completer.isCompleted) {
        completer.complete(state);
      }
    }
  }

  void _openMediaFromNotification(DownloadNotificationPayload payload) {
    final existing = downloadHistory.firstWhereOrNull(
      (v) => v.savePath == payload.savePath,
    );
    final target = existing ?? payload.toVideoModel();
    if (Get.key.currentState != null &&
        Get.currentRoute != Routes.videoDownloader) {
      Get.toNamed(Routes.videoDownloader);
    }
    changeTab(1);
    Future<void>.delayed(const Duration(milliseconds: 160), () {
      if (!isClosed && Get.key.currentState != null) {
        openMedia(target);
      }
    });
  }

  void loadHistoryOnBoot() {
    if (historyBox != null && historyBox!.isOpen) return;
    unawaited(_loadHistory());
  }

  Box? get _settingsBox => Hive.isBoxOpen(AppConstants.boxAppSettings)
      ? Hive.box(AppConstants.boxAppSettings)
      : null;

  void reloadPreferences() {
    final box = _settingsBox;
    if (box == null) return;
    isNotificationsEnabled.value =
        (box.get(_prefNotifs, defaultValue: true) ?? true) as bool;
    isAutoDownloadEnabled.value =
        (box.get(_prefAutoDownload, defaultValue: false) ?? false) as bool;
    saveToGallery.value =
        (box.get(_prefSaveToGallery, defaultValue: true) ?? true) as bool;
    final fmt = (box.get(_prefDefaultFormat, defaultValue: 'video') ?? 'video')
        as String;
    if (fmt == 'video' || fmt == 'audio') {
      defaultFormat.value = fmt;
      selectedFormat.value = fmt;
    }
    final qual = (box.get(_prefDefaultQuality, defaultValue: '1080p') ?? '1080p')
        as String;
    if (qualityOptions.contains(qual)) {
      defaultQuality.value = qual;
    }
    final audioQual = (box.get(_prefDefaultAudioQuality, defaultValue: '320kbps') ??
        '320kbps') as String;
    if (audioQualityOptions.contains(audioQual)) {
      defaultAudioQuality.value = audioQual;
    }
    final audioType =
        (box.get(_prefDefaultAudioType, defaultValue: 'mp3') ?? 'mp3')
            as String;
    if (audioTypeOptions.contains(audioType)) {
      defaultAudioType.value = audioType;
    }
  }

  void setNotificationsEnabled(bool value) {
    isNotificationsEnabled.value = value;
    _settingsBox?.put(_prefNotifs, value);
  }

  void setAutoDownloadEnabled(bool value) {
    isAutoDownloadEnabled.value = value;
    _settingsBox?.put(_prefAutoDownload, value);
  }

  void setSaveToGallery(bool value) {
    saveToGallery.value = value;
    _settingsBox?.put(_prefSaveToGallery, value);
  }

  void setDefaultFormat(String format) {
    if (format != 'video' && format != 'audio') return;
    defaultFormat.value = format;
    selectedFormat.value = format;
    _settingsBox?.put(_prefDefaultFormat, format);
  }

  void setDefaultQuality(String quality) {
    if (!qualityOptions.contains(quality)) return;
    defaultQuality.value = quality;
    _settingsBox?.put(_prefDefaultQuality, quality);
  }

  void setDefaultAudioQuality(String quality) {
    if (!audioQualityOptions.contains(quality)) return;
    defaultAudioQuality.value = quality;
    _settingsBox?.put(_prefDefaultAudioQuality, quality);
  }

  void setDefaultAudioType(String audioType) {
    final normalized = audioType.toLowerCase();
    if (!audioTypeOptions.contains(normalized)) return;
    defaultAudioType.value = normalized;
    _settingsBox?.put(_prefDefaultAudioType, normalized);
  }

  void changeTab(int index) {
    if (currentTab.value == index) return;
    currentTab.value = index;
  }

  Future<Box<VideoModel>?> _getHistoryBox() async {
    if (historyBox != null && historyBox!.isOpen) return historyBox;
    try {
      if (Hive.isBoxOpen('video_history')) {
        historyBox = Hive.box<VideoModel>('video_history');
      } else {
        historyBox = await Hive.openBox<VideoModel>('video_history');
      }
      return historyBox;
    } catch (e) {
      debugPrint('video_history box open error: $e');
      return null;
    }
  }

  final RxMap<String, String> _fileSizeCache = <String, String>{}.obs;
  final Set<String> _pendingSizeLookups = <String>{};

  Future<void> _loadHistory() async {
    try {
      final box = await _getHistoryBox();
      if (box != null) {
        final items = box.values.toList().reversed.toList();
        downloadHistory.assignAll(items);
        unawaited(_warmFileSizeCache(items));
      }
    } catch (_) {}
  }

  Future<void> _warmFileSizeCache(List<VideoModel> items) async {
    for (final item in items) {
      if (item.savePath.isNotEmpty && !_fileSizeCache.containsKey(item.savePath)) {
        await _resolveFileSize(item.savePath);
      }
    }
  }

  Future<void> calculateStorageUsage() async {
    try {
      final space = await getStorageSpace(
        lowOnSpaceThreshold: 1024 * 1024 * 1024,
        fractionDigits: 1,
      );
      final totalGB = space.total / (1024 * 1024 * 1024);
      final usedGB = (space.total - space.free) / (1024 * 1024 * 1024);
      storageTotalGB.value = double.parse(totalGB.toStringAsFixed(1));
      storageUsedMB.value = double.parse((usedGB * 1024).toStringAsFixed(1));
      storagePercent.value = space.usagePercent / 100.0;
    } catch (_) {
      storageTotalGB.value = 128.0;
      storageUsedMB.value = 28.9;
      storagePercent.value = 0.02;
    }
  }

  Future<void> calculateCacheSize() async {
    try {
      final tempDir = await getTemporaryDirectory();
      int totalSize = 0;
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            totalSize += await entity.length();
          }
        }
      }
      cacheSizeMB.value = double.parse((totalSize / (1024 * 1024)).toStringAsFixed(1));
    } catch (_) {
      cacheSizeMB.value = 12.5;
    }
  }

  Future<void> clearAppCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
      cacheSizeMB.value = 0.0;
      Get.snackbar('Cache Cleared', 'Freed up storage space successfully');
    } catch (_) {
      Get.snackbar('Error', 'Failed to clear cache');
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoFetchDebounce?.cancel();
    textEditingController.dispose();
    super.onClose();
  }

  StreamOption? _pickDefaultStream(List<StreamOption> streams, bool preferAudio) {
    if (streams.isEmpty) return null;
    if (!preferAudio) {
      final qualityTag = defaultQuality.value.replaceAll('p', '');
      return streams.firstWhere(
        (s) => !s.isAudioOnly && s.qualityLabel.contains(qualityTag),
        orElse: () => streams.firstWhere(
          (s) => !s.isAudioOnly,
          orElse: () => streams.first,
        ),
      );
    }

    final audioStreams = streams.where((s) => s.isAudioOnly).toList();
    if (audioStreams.isEmpty) return null;
    audioStreams.sort((a, b) => b.bitrate.compareTo(a.bitrate));

    final prefQuality = defaultAudioQuality.value;
    if (prefQuality == '128kbps') {
      return audioStreams.last;
    }
    if (prefQuality == '192kbps' && audioStreams.length >= 2) {
      return audioStreams[audioStreams.length ~/ 2];
    }
    return audioStreams.first;
  }

  void selectFormat(String format) {
    if (format != 'video' && format != 'audio') return;
    selectedFormat.value = format;
    final media = selectedMedia.value;
    if (media != null && media.streams.isNotEmpty) {
      selectedStream.value = _pickDefaultStream(
        media.streams,
        format == 'audio',
      );
    }
  }

  void onUrlChanged(String value) {
    urlController.value = value;
    updatePlatformFromUrl(value);
    _autoFetchDebounce?.cancel();

    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _lastResolvedUrl = '';
      clearPreview();
      return;
    }

    final uri = Uri.tryParse(trimmed);
    final isHttpUrl = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.');
    if (isHttpUrl && trimmed != _lastResolvedUrl) {
      _autoFetchDebounce = Timer(
        const Duration(milliseconds: 450),
        () => fetchVideoInfo(trimmed),
      );
    }
  }

  Future<void> pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty) {
      _autoFetchDebounce?.cancel();
      textEditingController.text = text;
      urlController.value = text;
      updatePlatformFromUrl(text);
      await fetchVideoInfo(text);
      if (isAutoDownloadEnabled.value && selectedMedia.value != null) {
        await downloadVideo(openOnComplete: true);
      }
    } else {
      Get.snackbar('Clipboard', 'No text found in clipboard');
    }
  }

  void clearError() {
    errorMessage.value = '';
  }

  void clearPreview() {
    _lastResolvedUrl = '';
    currentVideo.value = null;
    selectedMedia.value = null;
    selectedStream.value = null;
    resolvedItems.clear();
  }

  void selectMedia(ResolvedMedia media) {
    selectedMedia.value = media;
    selectedStream.value = media.isImageLike
        ? null
        : _pickDefaultStream(
            media.streams,
            selectedFormat.value == 'audio',
          );
    currentVideo.value = VideoModel(
      url: media.sourceUrl,
      title: media.title,
      thumbnailUrl: media.thumbnailUrl,
      savePath: '',
      downloadDate: DateTime.now(),
      mediaType: media.kind.name,
      platform: media.platform,
    );
  }

  Future<void> fetchVideoInfo(String url) async {
    final trimmed = url.trim();
    final parsedUri = Uri.tryParse(trimmed);
    if (trimmed.isEmpty || parsedUri == null || !parsedUri.hasScheme) {
      errorMessage.value = 'Please enter a valid URL';
      return;
    }
    if (isFetching.value && trimmed == _lastResolvedUrl) return;

    _autoFetchDebounce?.cancel();
    errorMessage.value = '';
    isFetching.value = true;
    clearPreview();
    unawaited(DownloadNotificationService.instance.acquireFetchWakeLock());

    try {
      final result = await _social.resolve(
        trimmed,
        audioOnly: selectedFormat.value == 'audio',
        videoQuality: defaultQuality.value.replaceAll('p', ''),
        audioBitrate: defaultAudioQuality.value.replaceAll('kbps', ''),
        audioFormat: defaultAudioType.value,
      );
      if (!result.isSuccess) {
        errorMessage.value =
            result.error ?? 'Failed to fetch media from this link.';
        return;
      }

      _lastResolvedUrl = trimmed;
      resolvedItems.assignAll(result.items);
      selectMedia(result.items.first);

      if (result.items.length > 1) {
        Get.snackbar(
          'Multiple media found',
          '${result.items.length} items found — pick one to save.',
          duration: const Duration(seconds: 3),
        );
      }
    } catch (_) {
      errorMessage.value =
          'Could not fetch media. Check your connection and try again.';
    } finally {
      unawaited(DownloadNotificationService.instance.releaseFetchWakeLock());
      isFetching.value = false;
    }
  }

  void pauseDownload() {
    if (!isDownloading.value || isPaused.value) return;
    if (_usingNativeDownload && Platform.isAndroid) {
      isDownloading.value = false;
      isPaused.value = true;
      downloadSpeedMBps.value = 0.0;
      downloadStatusText.value = 'Paused';
      unawaited(DownloadNotificationService.instance.pauseNativeDownload());
      return;
    }
    _pauseRequested = true;
    if (_downloadCancelToken != null && !_downloadCancelToken!.isCancelled) {
      _downloadCancelToken!.cancel('Paused by user');
    }
    isDownloading.value = false;
    isPaused.value = true;
    downloadSpeedMBps.value = 0.0;
    downloadStatusText.value = 'Paused';
  }

  void resumeDownload() {
    if (!isPaused.value) return;
    if (_usingNativeDownload && Platform.isAndroid) {
      isPaused.value = false;
      isDownloading.value = true;
      downloadStatusText.value = 'Resuming download...';
      unawaited(DownloadNotificationService.instance.resumeNativeDownload());
      return;
    }
    if (_activeMedia == null) return;
    isPaused.value = false;
    _pauseRequested = false;
    selectedMedia.value = _activeMedia;
    unawaited(
      downloadVideo(
        customStream: _activeStream,
        openOnComplete: _activeOpenOnComplete,
        isResumeAttempt: true,
      ),
    );
  }

  void cancelDownload() {
    if (_usingNativeDownload && Platform.isAndroid) {
      _usingNativeDownload = false;
      isPaused.value = false;
      isDownloading.value = false;
      downloadProgress.value = 0.0;
      downloadReceivedBytes.value = 0;
      downloadTotalBytes.value = 0;
      downloadSpeedMBps.value = 0.0;
      downloadStatusText.value = 'Cancelled';
      unawaited(DownloadNotificationService.instance.cancelNativeDownload());
      return;
    }
    _pauseRequested = false;
    errorMessage.value = '';
    isPaused.value = false;
    if (_downloadCancelToken != null && !_downloadCancelToken!.isCancelled) {
      _downloadCancelToken!.cancel('Cancelled by user');
    }
    final partialPath = _activeSavePath;
    if (partialPath != null && partialPath.isNotEmpty) {
      final partial = File(partialPath);
      if (partial.existsSync()) {
        try {
          partial.deleteSync();
        } catch (_) {}
      }
    }
    _clearActiveDownloadSession();
    isDownloading.value = false;
    downloadProgress.value = 0.0;
    downloadReceivedBytes.value = 0;
    downloadTotalBytes.value = 0;
    downloadSpeedMBps.value = 0.0;
    downloadStatusText.value = 'Cancelled';
  }

  void _clearActiveDownloadSession() {
    _activeMedia = null;
    _activeStream = null;
    _activeDownloadUrl = null;
    _activeSavePath = null;
    _activeSaveDir = null;
    _activeBaseName = null;
    _activeStamp = null;
    _activeFileName = null;
    _activeIsAudio = false;
    _activeIsImage = false;
    _activeOpenOnComplete = false;
  }

  static const Set<String> _imageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'heic',
    'bmp',
  };

  static const Set<String> _videoExtensions = {
    'mp4',
    'webm',
    'mov',
    'mkv',
    'm4v',
  };

  static String? _extractExtension(String input) {
    final clean = input.split('?').first.split('#').first.trim();
    if (!clean.contains('.')) return null;
    final lastSegment = clean.split('/').last;
    if (!lastSegment.contains('.')) return null;
    final ext = lastSegment.split('.').last.trim().toLowerCase();
    if (ext.isEmpty || ext.length > 5) return null;
    return ext;
  }

  /// Resolves the output container extension without forcing `.mp4` on images, GIFs, or Audio.
  /// Extracts total byte size from an HTTP `Content-Range` header such as
  /// `bytes 1024-4095/8192`. Returns `null` if unknown or `*`.
  static int? parseContentRangeTotal(String? contentRange) {
    if (contentRange == null || contentRange.isEmpty) return null;
    final slashIdx = contentRange.lastIndexOf('/');
    if (slashIdx < 0 || slashIdx == contentRange.length - 1) return null;
    final totalStr = contentRange.substring(slashIdx + 1).trim();
    if (totalStr == '*') return null;
    final parsed = int.tryParse(totalStr);
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  static String resolveMediaContainer({
    required ResolvedMedia media,
    required StreamOption? activeStream,
    required bool isAudio,
    required String defaultAudioType,
    required String downloadUrl,
  }) {
    if (isAudio) {
      final streamExt = activeStream?.container.trim().toLowerCase() ?? '';
      if (streamExt == 'mp3' ||
          streamExt == 'm4a' ||
          streamExt == 'aac' ||
          streamExt == 'opus' ||
          streamExt == 'ogg') {
        return streamExt;
      }
      final fallbackAudio = defaultAudioType.trim().toLowerCase();
      return (fallbackAudio == 'm4a' || fallbackAudio == 'mp3')
          ? fallbackAudio
          : 'mp3';
    }

    if (media.isImageLike) {
      final fileExt = _extractExtension(media.filename);
      if (fileExt != null && _imageExtensions.contains(fileExt)) {
        return fileExt;
      }
      final urlPath = Uri.tryParse(downloadUrl)?.path ?? downloadUrl;
      final urlExt = _extractExtension(urlPath);
      if (urlExt != null && _imageExtensions.contains(urlExt)) {
        return urlExt;
      }
      return media.kind == MediaKind.gif ? 'gif' : 'jpg';
    }

    final streamExt = activeStream?.container.trim().toLowerCase() ?? '';
    if (streamExt.isNotEmpty) {
      return streamExt;
    }

    final fileExt = _extractExtension(media.filename);
    if (fileExt != null && _videoExtensions.contains(fileExt)) {
      return fileExt;
    }
    final urlPath = Uri.tryParse(downloadUrl)?.path ?? downloadUrl;
    final urlExt = _extractExtension(urlPath);
    if (urlExt != null && _videoExtensions.contains(urlExt)) {
      return urlExt;
    }
    return 'mp4';
  }

  /// Infers an image container extension from an HTTP `Content-Type` header.
  static String? imageExtensionFromContentType(String? contentType) {
    final ct = (contentType ?? '').split(';').first.trim().toLowerCase();
    switch (ct) {
      case 'image/jpeg':
      case 'image/jpg':
        return 'jpg';
      case 'image/png':
        return 'png';
      case 'image/gif':
        return 'gif';
      case 'image/webp':
        return 'webp';
      default:
        return null;
    }
  }

  Future<bool> _saveToGallerySafe(
    String path, {
    required bool isImage,
  }) async {
    try {
      final result = await (isImage
              ? GallerySaver.saveImage(path, albumName: 'ToolMate')
              : GallerySaver.saveVideo(path, albumName: 'ToolMate'))
          .timeout(const Duration(seconds: 6));
      if (result == true) return true;
    } catch (e) {
      Get.log('Gallery save warning ($path): $e');
    }
    // Keep completed media in app storage even if platform gallery scanning times out or declines a format.
    return File(path).exists();
  }

  Future<String> _getPublicSaveDirectory({
    required bool isAudio,
    required bool isImage,
  }) async {
    if (Platform.isAndroid) {
      try {
        Directory publicDir;
        if (isAudio) {
          publicDir = Directory('/storage/emulated/0/Download/Toolmate/Music');
        } else if (isImage) {
          publicDir = Directory('/storage/emulated/0/Download/Toolmate/Pictures');
        } else {
          publicDir = Directory('/storage/emulated/0/Download/Toolmate/Videos');
        }
        if (!publicDir.existsSync()) {
          await publicDir.create(recursive: true);
        }
        return publicDir.path;
      } catch (e) {
        debugPrint('Failed to create public Download/Toolmate dir: $e');
        try {
          final downloadDir = Directory('/storage/emulated/0/Download/Toolmate');
          if (!downloadDir.existsSync()) {
            await downloadDir.create(recursive: true);
          }
          return downloadDir.path;
        } catch (_) {}
      }
    }
    // Fallback or iOS
    final docsDir = await getApplicationDocumentsDirectory();
    final mediaDir = Directory('${docsDir.path}/toolmate_media');
    if (!mediaDir.existsSync()) {
      await mediaDir.create(recursive: true);
    }
    return mediaDir.path;
  }

  Map<String, String> _buildDownloadHeaders(String platform, String url) {
    final host = (Uri.tryParse(url)?.host ?? '').toLowerCase();
    return {
      'User-Agent':
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
      'Accept': 'video/mp4,audio/mp4,audio/mpeg,image/webp,image/jpeg,*/*',
      'Accept-Language': 'en-US,en;q=0.9',
      if (platform == 'YouTube' || host.contains('googlevideo'))
        'Referer': 'https://www.youtube.com/',
      if (platform == 'Instagram' || host.contains('cdninstagram'))
        'Referer': 'https://www.instagram.com/',
      if (platform == 'Facebook' || host.contains('fbcdn'))
        'Referer': 'https://www.facebook.com/',
      if (platform == 'TikTok' || host.contains('tiktok'))
        'Referer': 'https://www.tiktok.com/',
      if (platform == 'Pinterest' || host.contains('pinimg'))
        'Referer': 'https://www.pinterest.com/',
      if (platform == 'X / Twitter' || host.contains('twimg'))
        'Referer': 'https://x.com/',
    };
  }

  Future<VideoModel?> downloadVideo({
    StreamOption? customStream,
    bool openOnComplete = false,
    bool isRetryAttempt = false,
    bool isResumeAttempt = false,
  }) async {
    final media = isResumeAttempt
        ? (_activeMedia ?? selectedMedia.value)
        : selectedMedia.value;
    if (media == null) return null;
    if (!isResumeAttempt && !(await _requestPermissions())) return null;

    final activeStream = isResumeAttempt
        ? (_activeStream ?? customStream ?? selectedStream.value)
        : (customStream ?? selectedStream.value);
    final isImage = isResumeAttempt ? _activeIsImage : media.isImageLike;
    final isAudio = isResumeAttempt
        ? _activeIsAudio
        : (!isImage &&
            (activeStream?.isAudioOnly == true ||
                selectedFormat.value == 'audio' ||
                media.isAudio));

    StreamOption? effectiveStream = activeStream;
    if (isAudio && (effectiveStream == null || !effectiveStream.isAudioOnly)) {
      effectiveStream = media.streams.firstWhereOrNull((s) => s.isAudioOnly);
    }
    final downloadUrl = isResumeAttempt
        ? (_activeDownloadUrl ?? effectiveStream?.url ?? media.downloadUrl)
        : (effectiveStream?.url ?? media.downloadUrl);

    final container = resolveMediaContainer(
      media: media,
      activeStream: effectiveStream,
      isAudio: isAudio,
      defaultAudioType: defaultAudioType.value,
      downloadUrl: downloadUrl,
    );

    _pauseRequested = false;
    errorMessage.value = '';
    isPaused.value = false;
    isDownloading.value = true;
    activeDownloadTitle.value = media.title;
    if (!isResumeAttempt) {
      downloadProgress.value = 0.0;
      downloadReceivedBytes.value = 0;
      downloadTotalBytes.value = activeStream?.sizeBytes ?? 0;
    }
    downloadSpeedMBps.value = 0.0;
    downloadStatusText.value = isResumeAttempt
        ? 'Resuming download...'
        : 'Connecting to server...';

    final cancelToken = dio.CancelToken();
    _downloadCancelToken = cancelToken;
    String? savePath;

    try {
      final saveDir = isResumeAttempt && _activeSaveDir != null
          ? _activeSaveDir!
          : await _getPublicSaveDirectory(
              isAudio: isAudio,
              isImage: isImage,
            );
      final safeName = media.filename
          .replaceAll(RegExp(r'[^\w.\-]'), '_')
          .replaceAll(RegExp(r'_+'), '_');
      final stamp = isResumeAttempt && _activeStamp != null
          ? _activeStamp!
          : DateTime.now().millisecondsSinceEpoch;
      final rawBase =
          safeName.contains('.') ? safeName.split('.').first : safeName;
      final baseName = isResumeAttempt && _activeBaseName != null
          ? _activeBaseName!
          : (rawBase.isEmpty ? 'media' : rawBase);
      var fileName = isResumeAttempt && _activeFileName != null
          ? _activeFileName!
          : '${baseName}_$stamp.$container';
      var finalPath = isResumeAttempt && _activeSavePath != null
          ? _activeSavePath!
          : '$saveDir/$fileName';
      savePath = finalPath;

      _activeMedia = media;
      _activeStream = effectiveStream;
      _activeDownloadUrl = downloadUrl;
      _activeSavePath = finalPath;
      _activeSaveDir = saveDir;
      _activeBaseName = baseName;
      _activeStamp = stamp;
      _activeFileName = fileName;
      _activeIsAudio = isAudio;
      _activeIsImage = isImage;
      _activeOpenOnComplete = openOnComplete;

      if (Platform.isAndroid && !isResumeAttempt) {
        final displayTitle = activeStream != null
            ? '${media.title} [${activeStream.qualityLabel}]'
            : media.title;
        final mediaTypeString = isAudio ? 'audio' : media.kind.name;
        final musicCopyPath = isAudio
            ? '/storage/emulated/0/Music/Toolmate/$fileName'
            : null;
        final completer = Completer<Map<String, dynamic>?>();
        _nativeDownloadCompleter = completer;

        final started = await DownloadNotificationService.instance.startNativeDownload(
          url: downloadUrl,
          savePath: finalPath,
          musicCopyPath: musicCopyPath,
          title: displayTitle,
          sourceUrl: media.sourceUrl,
          thumbnailUrl: media.thumbnailUrl,
          mediaType: mediaTypeString,
          platform: media.platform,
          headers: _buildDownloadHeaders(media.platform, downloadUrl),
          isImage: isImage,
          isAudio: isAudio,
          totalBytes: effectiveStream?.sizeBytes ?? activeStream?.sizeBytes ?? 0,
        );

        if (started) {
          _usingNativeDownload = true;
          final state = await completer.future;
          _nativeDownloadCompleter = null;
          _usingNativeDownload = false;

          final status = (state?['status'] ?? '').toString();
          if (status == 'completed') {
            final savedPath = (state?['savePath'] ?? finalPath).toString();
            // Clear pending list so _syncFromNativeService won't re-add it.
            await DownloadNotificationService.instance.consumePendingCompleted();
            final completed = VideoModel(
              url: media.sourceUrl,
              title: displayTitle,
              thumbnailUrl: media.thumbnailUrl,
              savePath: savedPath,
              downloadDate: DateTime.now(),
              mediaType: mediaTypeString,
              platform: media.platform,
            );
            final box = await _getHistoryBox();
            if (box != null && !box.values.any((v) => v.savePath == savedPath)) {
              await box.add(completed);
            }
            await _loadHistory();
            unawaited(calculateStorageUsage());
            unawaited(calculateCacheSize());
            clearPreview();
            urlController.value = '';
            textEditingController.clear();
            changeTab(1);
            _clearActiveDownloadSession();
            if (openOnComplete) {
              openMedia(completed);
            }
            return completed;
          } else if (status == 'cancelled') {
            _clearActiveDownloadSession();
            Get.snackbar('Cancelled', 'Download cancelled.');
            return null;
          } else {
            final errCode = (state?['errorCode'] as num?)?.toInt();
            if (errCode == 403 && !isRetryAttempt && media.sourceUrl.isNotEmpty) {
              downloadStatusText.value = 'Refreshing expired link...';
              final freshResult = await _social.resolve(media.sourceUrl);
              if (freshResult.isSuccess && freshResult.items.isNotEmpty) {
                selectMedia(freshResult.items.first);
                return await downloadVideo(
                  customStream: customStream,
                  openOnComplete: openOnComplete,
                  isRetryAttempt: true,
                );
              }
            }
            _clearActiveDownloadSession();
            if (Get.isDialogOpen ?? false) {
              Get.back();
            }
            errorMessage.value = errCode == 403
                ? 'Download Failed (HTTP 403): Link expired or post restricted. Try refreshing or re-pasting the link.'
                : (errCode == 404
                    ? 'Download Failed (HTTP 404): Media file not found on server.'
                    : 'Download Failed: Network error or connection refused by server.');
            return null;
          }
        }
        _nativeDownloadCompleter = null;
      }

      final partialFile = File(finalPath);
      final existingBytes =
          isResumeAttempt && partialFile.existsSync() ? partialFile.lengthSync() : 0;

      final headers = <String, dynamic>{
        ..._buildDownloadHeaders(media.platform, downloadUrl),
        if (existingBytes > 0) 'Range': 'bytes=$existingBytes-',
      };

      final dlDio = dio.Dio();
      final response = await dlDio.get<dio.ResponseBody>(
        downloadUrl,
        cancelToken: cancelToken,
        options: dio.Options(
          responseType: dio.ResponseType.stream,
          headers: headers,
          followRedirects: true,
          validateStatus: (s) => s != null && s < 400,
        ),
      );

      final isPartialResponse =
          response.statusCode == 206 && existingBytes > 0;
      var received = isPartialResponse ? existingBytes : 0;
      final contentLength =
          int.tryParse(response.headers.value(dio.Headers.contentLengthHeader) ?? '') ??
              0;
      final contentRangeTotal = parseContentRangeTotal(
        response.headers.value('content-range'),
      );
      var total = contentRangeTotal ??
          (isPartialResponse
              ? (contentLength > 0
                  ? existingBytes + contentLength
                  : downloadTotalBytes.value)
              : (contentLength > 0
                  ? contentLength
                  : (activeStream?.sizeBytes ?? 0)));

      downloadReceivedBytes.value = received;
      if (total > 0) {
        downloadTotalBytes.value = total;
        downloadProgress.value = (received / total).clamp(0.0, 1.0);
      }

      final raf = await partialFile.open(
        mode: isPartialResponse ? FileMode.append : FileMode.write,
      );
      var lastTick = DateTime.now();
      var lastBytes = received;

      try {
        final stream = response.data?.stream;
        if (stream != null) {
          await for (final chunk in stream) {
            if (cancelToken.isCancelled) break;
            await raf.writeFrom(chunk);
            received += chunk.length;
            downloadReceivedBytes.value = received;
            if (total > 0) {
              downloadTotalBytes.value = total;
              downloadProgress.value = (received / total).clamp(0.0, 1.0);
            }
            final now = DateTime.now();
            final elapsedMs = now.difference(lastTick).inMilliseconds;
            if (elapsedMs >= 350) {
              final deltaBytes = received - lastBytes;
              downloadSpeedMBps.value =
                  (deltaBytes / (1024 * 1024)) / (elapsedMs / 1000.0);
              lastTick = now;
              lastBytes = received;
            }
            downloadStatusText.value = isAudio
                ? 'Downloading audio track...'
                : 'Downloading ${activeStream?.qualityLabel ?? (isImage ? "image" : "media")}...';
          }
        }
      } finally {
        await raf.flush();
        await raf.close();
      }

      if (cancelToken.isCancelled) {
        if (_pauseRequested) {
          return null;
        }
        throw dio.DioException.requestCancelled(
          requestOptions: response.requestOptions,
          reason: cancelToken.cancelError ?? 'Cancelled by user',
        );
      }

      if (isImage) {
        final ctExt = imageExtensionFromContentType(
          response.headers.value(dio.Headers.contentTypeHeader),
        );
        if (ctExt != null) {
          final currentExt = _extractExtension(finalPath);
          final sameJpeg = currentExt == 'jpeg' && ctExt == 'jpg';
          if (!sameJpeg && currentExt != ctExt) {
            final renamedPath = '$saveDir/${baseName}_$stamp.$ctExt';
            try {
              final renamed = await File(finalPath).rename(renamedPath);
              finalPath = renamed.path;
              savePath = finalPath;
              fileName = renamedPath.split('/').last;
            } catch (_) {}
          }
        }
      }

      downloadProgress.value = 1.0;
      downloadStatusText.value = 'Saving to public storage...';

      // Also copy audio track to Music folder on Android so music players auto-scan it!
      if (isAudio && Platform.isAndroid) {
        try {
          final musicDir = Directory('/storage/emulated/0/Music/Toolmate');
          if (!musicDir.existsSync()) {
            await musicDir.create(recursive: true);
          }
          final musicFilePath = '${musicDir.path}/$fileName';
          await File(finalPath).copy(musicFilePath);
        } catch (e) {
          debugPrint('Audio Music folder copy notice: $e');
        }
      }

      bool saved;
      if (isAudio) {
        saved = true;
      } else {
        saved = await _saveToGallerySafe(finalPath, isImage: isImage);
      }

      if (saved) {
        final mediaTypeString = isAudio ? 'audio' : media.kind.name;
        final completed = VideoModel(
          url: media.sourceUrl,
          title: activeStream != null
              ? '${media.title} [${activeStream.qualityLabel}]'
              : media.title,
          thumbnailUrl: media.thumbnailUrl,
          savePath: finalPath,
          downloadDate: DateTime.now(),
          mediaType: mediaTypeString,
          platform: media.platform,
        );
        final box = await _getHistoryBox();
        if (box != null) {
          await box.add(completed);
        }
        await _loadHistory();
        unawaited(calculateStorageUsage());
        unawaited(calculateCacheSize());
        clearPreview();
        urlController.value = '';
        textEditingController.clear();
        changeTab(1);
        _clearActiveDownloadSession();
        if (openOnComplete) {
          openMedia(completed);
        }
        return completed;
      } else {
        _clearActiveDownloadSession();
        errorMessage.value = 'Failed to save media to device storage.';
        return null;
      }
    } on dio.DioException catch (e) {
      if (dio.CancelToken.isCancel(e)) {
        if (_pauseRequested) {
          return null;
        }
        if (savePath != null) {
          final partial = File(savePath);
          if (await partial.exists()) {
            try {
              await partial.delete();
            } catch (_) {}
          }
        }
        _clearActiveDownloadSession();
        Get.snackbar('Cancelled', 'Download cancelled.');
        return null;
      }

      // Auto-retry on HTTP 403 Forbidden link expiry
      if (e.response?.statusCode == 403 && !isRetryAttempt && media.sourceUrl.isNotEmpty) {
        Get.log('403 Forbidden received. Auto-refreshing link for ${media.sourceUrl}...');
        downloadStatusText.value = 'Refreshing expired link...';
        final freshResult = await _social.resolve(media.sourceUrl);
        if (freshResult.isSuccess && freshResult.items.isNotEmpty) {
          final freshMedia = freshResult.items.first;
          selectMedia(freshMedia);
          return await downloadVideo(
            customStream: customStream,
            openOnComplete: openOnComplete,
            isRetryAttempt: true,
          );
        }
      }

      Get.log('Download error: $e');
      _clearActiveDownloadSession();

      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      final status = e.response?.statusCode;
      if (status == 403) {
        errorMessage.value =
            'Download Failed (HTTP 403): Link expired or post restricted. Try refreshing or re-pasting the link.';
      } else if (status == 404) {
        errorMessage.value =
            'Download Failed (HTTP 404): Media file not found on server.';
      } else {
        errorMessage.value =
            'Download Failed: Network error or connection refused by server.';
      }
      return null;
    } catch (e) {
      Get.log('Download error: $e');
      _clearActiveDownloadSession();
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }
      errorMessage.value = 'Failed to download media.';
      return null;
    } finally {
      if (identical(_downloadCancelToken, cancelToken)) {
        _downloadCancelToken = null;
      }
      isDownloading.value = false;
    }
  }

  Future<void> downloadBatch(List<String> urls) async {
    final cleaned = urls
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && (Uri.tryParse(e)?.hasScheme ?? false))
        .toList();
    if (cleaned.isEmpty) {
      Get.snackbar('Batch Queue', 'Please enter at least one valid URL');
      return;
    }
    if (!(await _requestPermissions())) return;

    isBatchDownloading.value = true;
    batchTotalCount.value = cleaned.length;
    batchCurrentIndex.value = 0;
    batchSuccessCount.value = 0;

    try {
      for (var i = 0; i < cleaned.length; i++) {
        batchCurrentIndex.value = i + 1;
        final result = await _social.resolve(
          cleaned[i],
          audioOnly: selectedFormat.value == 'audio',
          videoQuality: defaultQuality.value.replaceAll('p', ''),
        );
        if (!result.isSuccess || result.items.isEmpty) continue;
        selectMedia(result.items.first);
        final saved = await downloadVideo();
        if (saved != null) {
          batchSuccessCount.value++;
        }
      }
      Get.snackbar(
        'Batch Complete',
        'Downloaded ${batchSuccessCount.value} of ${cleaned.length} items.',
      );
    } finally {
      isBatchDownloading.value = false;
    }
  }

  String formatBytes(int bytes) {
    if (bytes <= 0) return '0.0 MB';
    final mb = bytes / (1024 * 1024);
    if (mb < 1.0) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> shareVideo(VideoModel video) async {
    final file = File(video.savePath);
    if (file.existsSync()) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(video.savePath)], text: video.title),
      );
    } else {
      await SharePlus.instance.share(
        ShareParams(text: '${video.title}\n${video.url}'),
      );
    }
  }

  Future<void> deleteVideo(VideoModel video) async {
    await video.delete();
    _fileSizeCache.remove(video.savePath);
    final file = File(video.savePath);
    if (await file.exists()) {
      try {
        await file.delete();
      } catch (_) {}
    }
    await _loadHistory();
    unawaited(calculateStorageUsage());
    Get.snackbar('Deleted', 'Removed successfully.');
  }

  void copyLink(VideoModel video) {
    Clipboard.setData(ClipboardData(text: video.url));
    Get.snackbar('Copied', 'Link copied to clipboard');
  }

  void playVideo(VideoModel video) => openMedia(video);

  void openMedia(VideoModel video) {
    final file = File(video.savePath);
    if (!file.existsSync() && !video.isImage) {
      Get.snackbar('Not found', 'File not found on device.');
      return;
    }

    if (video.isImage) {
      Get.to(() => ImageViewerScreen(media: video));
      return;
    }

    if (video.mediaType == 'audio' ||
        video.savePath.endsWith('.m4a') ||
        video.savePath.endsWith('.mp3')) {
      final audioTracks = downloadHistory
          .where((v) =>
              v.mediaType == 'audio' ||
              v.savePath.endsWith('.m4a') ||
              v.savePath.endsWith('.mp3'))
          .toList();
      Get.to(() => AudioPlayerScreen(
            audio: video,
            playlist: audioTracks.isNotEmpty ? audioTracks : [video],
          ));
      return;
    }

    if (file.existsSync()) {
      Get.to(() => VideoPlayerScreen(video: video));
    } else {
      Get.snackbar('Not found', 'File not found on device.');
    }
  }

  String getFileSize(String path) {
    if (path.isEmpty) return '-- MB';
    final cached = _fileSizeCache[path];
    if (cached != null) return cached;
    if (!_pendingSizeLookups.contains(path)) {
      _pendingSizeLookups.add(path);
      unawaited(_resolveFileSize(path));
    }
    return '-- MB';
  }

  Future<void> _resolveFileSize(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.length();
        final mb = bytes / (1024 * 1024);
        _fileSizeCache[path] = '${mb.toStringAsFixed(1)} MB';
        return;
      }
    } catch (_) {}
    _fileSizeCache[path] = '-- MB';
  }

  Future<void> clearHistory() async {
    for (final v in downloadHistory) {
      final f = File(v.savePath);
      if (await f.exists()) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
    final box = await _getHistoryBox();
    if (box != null) {
      await box.clear();
    }
    _fileSizeCache.clear();
    downloadHistory.clear();
    unawaited(calculateStorageUsage());
  }

  Future<bool> _requestPermissions() async {
    if (Platform.isAndroid && isNotificationsEnabled.value) {
      try {
        final notifStatus = await Permission.notification.status;
        if (!notifStatus.isGranted && !notifStatus.isPermanentlyDenied) {
          await Permission.notification.request();
        }
      } catch (_) {}
    }
    if (!saveToGallery.value) return true;
    bool isGranted = false;
    bool isPermanentlyDenied = false;

    if (Platform.isAndroid) {
      var vStatus = await Permission.videos.request();
      if (vStatus.isGranted) {
        isGranted = true;
      } else if (vStatus.isPermanentlyDenied) {
        isPermanentlyDenied = true;
      }
      if (!isGranted) {
        final photos = await Permission.photos.request();
        if (photos.isGranted) {
          isGranted = true;
        } else if (photos.isPermanentlyDenied) {
          isPermanentlyDenied = true;
        }
      }
      if (!isGranted) {
        var status = await Permission.storage.request();
        if (status.isGranted) {
          isGranted = true;
        } else if (status.isPermanentlyDenied) {
          isPermanentlyDenied = true;
        }
      }
    } else if (Platform.isIOS) {
      var status = await Permission.photosAddOnly.request();
      if (status.isGranted) {
        isGranted = true;
      } else if (status.isPermanentlyDenied) {
        isPermanentlyDenied = true;
      } else {
        var pStatus = await Permission.photos.request();
        if (pStatus.isGranted) {
          isGranted = true;
        } else if (pStatus.isPermanentlyDenied) {
          isPermanentlyDenied = true;
        }
      }
    }

    if (isGranted) return true;

    if (isPermanentlyDenied) {
      Get.dialog(
        AnimatedDialogShell(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppUi.brandDeep.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.folder_open_rounded,
                  color: AppUi.brandDeep,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Permission Required',
                style: openSansBold.copyWith(fontSize: 17),
              ),
              const SizedBox(height: 8),
              const Text(
                'Storage permission is required to save media to Photos Gallery. Please enable it in app settings.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppUi.brandDeep,
                      ),
                      onPressed: () {
                        Get.back();
                        openAppSettings();
                      },
                      child: const Text(
                        'Open Settings',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } else {
      Get.snackbar(
        'Permission Denied',
        'Storage permission is required to save media.',
      );
    }
    return false;
  }
}
