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
import 'package:permission_handler/permission_handler.dart';
import 'package:storage_space/storage_space.dart';

class VideoDownloaderController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late TabController tabController;

  /// Current 4-Tab Navigation Index (0: Home, 1: Downloads, 2: Music, 3: Settings).
  final currentTab = 0.obs;

  /// Selected Download Format ('video' MP4 vs 'audio' MP3).
  final selectedFormat = 'video'.obs;

  /// Selected Downloads Category Filter ('All', 'Completed', 'Downloading', 'Failed').
  final selectedFilter = 'All'.obs;

  /// Music Search Query
  final musicSearchQuery = ''.obs;

  /// Settings Toggles
  final isNotificationsEnabled = true.obs;
  final isAutoDownloadEnabled = false.obs;
  final isDarkMode = true.obs;

  /// Storage Space Gauge Stats
  final storageUsedMB = 0.0.obs;
  final storageTotalGB = 128.0.obs;
  final storagePercent = 0.0.obs;

  /// Cache Size Stat
  final cacheSizeMB = 0.0.obs;

  final urlController = ''.obs;
  final textEditingController = TextEditingController();

  /// All media items found for the pasted link (multi-image posts, etc.).
  final RxList<ResolvedMedia> resolvedItems = <ResolvedMedia>[].obs;

  /// Currently selected item for save preview.
  final Rxn<ResolvedMedia> selectedMedia = Rxn<ResolvedMedia>();

  /// Currently selected stream quality (e.g. 1080p, 720p, MP3 audio).
  final Rxn<StreamOption> selectedStream = Rxn<StreamOption>();

  final isFetching = false.obs;
  final isDownloading = false.obs;
  final downloadProgress = 0.0.obs;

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
      final result = await _social.resolve(url.trim());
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

      await downloadVideo(customStream: stream720p);
    } catch (e) {
      Get.snackbar('Error', 'Failed to complete quick download.');
    }
  }

  late final PageController downloaderPageController;

  @override
  void onInit() {
    super.onInit();
    downloaderPageController = PageController();
    tabController = TabController(length: 2, vsync: this);
    _loadHistory();
    calculateStorageUsage();
    calculateCacheSize();
  }

  void changeTab(int index) {
    currentTab.value = index;
    if (downloaderPageController.hasClients) {
      downloaderPageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOutCubic,
      );
    }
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

  Future<void> _loadHistory() async {
    try {
      final box = await _getHistoryBox();
      if (box != null) {
        downloadHistory.assignAll(box.values.toList().reversed);
      }
    } catch (_) {}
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
      if (tempDir.existsSync()) {
        final files = tempDir.listSync(recursive: true);
        for (final file in files) {
          if (file is File) {
            totalSize += file.lengthSync();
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
    downloaderPageController.dispose();
    tabController.dispose();
    textEditingController.dispose();
    super.onClose();
  }

  Future<void> pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data != null && data.text != null && data.text!.isNotEmpty) {
      textEditingController.text = data.text!;
      urlController.value = data.text!;
      updatePlatformFromUrl(data.text!);
    } else {
      Get.snackbar('Clipboard', 'No text found in clipboard');
    }
  }

  void clearPreview() {
    currentVideo.value = null;
    selectedMedia.value = null;
    selectedStream.value = null;
    resolvedItems.clear();
  }

  void selectMedia(ResolvedMedia media) {
    selectedMedia.value = media;
    if (media.streams.isNotEmpty) {
      selectedStream.value = media.streams.first;
    } else {
      selectedStream.value = null;
    }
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
    final parsedUri = Uri.tryParse(url.trim());
    if (url.trim().isEmpty || parsedUri == null || !parsedUri.hasScheme) {
      Get.snackbar('Error', 'Please enter a valid URL');
      return;
    }

    isFetching.value = true;
    clearPreview();

    try {
      final result = await _social.resolve(url.trim());
      if (!result.isSuccess) {
        Get.snackbar(
          'Error',
          result.error ?? 'Failed to fetch media from this link.',
        );
        return;
      }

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
      Get.snackbar('Error', 'An unexpected error occurred.');
    } finally {
      isFetching.value = false;
    }
  }

  Future<void> downloadVideo({StreamOption? customStream}) async {
    final media = selectedMedia.value;
    if (media == null) return;
    if (!(await _requestPermissions())) return;

    final activeStream = customStream ?? selectedStream.value;
    final downloadUrl = activeStream?.url ?? media.downloadUrl;
    final isAudio = activeStream?.isAudioOnly ?? media.isAudio;
    final container = activeStream?.container ?? (isAudio ? 'm4a' : 'mp4');

    isDownloading.value = true;
    downloadProgress.value = 0.0;

    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final mediaDir = Directory('${docsDir.path}/toolmate_media');
      if (!mediaDir.existsSync()) {
        await mediaDir.create(recursive: true);
      }
      final safeName = media.filename
          .replaceAll(RegExp(r'[^\w.\-]'), '_')
          .replaceAll(RegExp(r'_+'), '_');
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final baseName = safeName.contains('.') ? safeName.split('.').first : safeName;
      final fileName = '${baseName}_$stamp.$container';
      final savePath = '${mediaDir.path}/$fileName';

      final dlDio = dio.Dio();
      await dlDio.download(
        downloadUrl,
        savePath,
        onReceiveProgress: (received, total) {
          if (total != -1) downloadProgress.value = received / total;
        },
        options: dio.Options(
          headers: {
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
            'Accept': '*/*',
            if (media.platform == 'YouTube') 'Referer': 'https://www.youtube.com/',
          },
          followRedirects: true,
          validateStatus: (s) => s != null && s < 400,
        ),
      );

      bool? saved;
      if (media.kind == MediaKind.image || media.kind == MediaKind.gif) {
        saved = await GallerySaver.saveImage(savePath, albumName: 'ToolMate');
      } else if (!isAudio) {
        saved = await GallerySaver.saveVideo(savePath, albumName: 'ToolMate');
      } else {
        saved = true;
      }

      if (saved == true) {
        final mediaTypeString = isAudio ? 'audio' : media.kind.name;
        final completed = VideoModel(
          url: media.sourceUrl,
          title: activeStream != null
              ? '${media.title} [${activeStream.qualityLabel}]'
              : media.title,
          thumbnailUrl: media.thumbnailUrl,
          savePath: savePath,
          downloadDate: DateTime.now(),
          mediaType: mediaTypeString,
          platform: media.platform,
        );
        final box = await _getHistoryBox();
        if (box != null) {
          await box.add(completed);
        }
        await _loadHistory();
        clearPreview();
        urlController.value = '';
        textEditingController.clear();
        tabController.animateTo(1);
        openMedia(completed);
      } else {
        Get.snackbar('Error', 'Failed to save media.');
      }
    } catch (e) {
      Get.log('Download error: $e');
      Get.snackbar('Error', 'Failed to download media.');
    } finally {
      isDownloading.value = false;
    }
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
    final file = File(video.savePath);
    if (file.existsSync()) {
      try {
        await file.delete();
      } catch (_) {}
    }
    _loadHistory();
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
    try {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.lengthSync();
        final mb = bytes / (1024 * 1024);
        return '${mb.toStringAsFixed(1)} MB';
      }
    } catch (_) {}
    return '-- MB';
  }

  Future<void> clearHistory() async {
    for (final v in downloadHistory) {
      final f = File(v.savePath);
      if (f.existsSync()) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
    final box = await _getHistoryBox();
    if (box != null) {
      await box.clear();
    }
    downloadHistory.clear();
  }

  Future<bool> _requestPermissions() async {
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
      Get.defaultDialog(
        title: 'Permission Required',
        middleText:
            'Storage permission is required to save media. Please enable it in app settings.',
        textConfirm: 'Open Settings',
        textCancel: 'Cancel',
        confirmTextColor: Colors.white,
        onConfirm: () {
          Get.back();
          openAppSettings();
        },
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
