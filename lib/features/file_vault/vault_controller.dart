import 'dart:io';

import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../video_downloader/image_viewer_screen.dart';
import '../video_downloader/video_model.dart';
import '../video_downloader/video_player_screen.dart';

class VaultController extends GetxController {
  static const _boxName = 'app_settings';
  static const _pinKey = 'vault_pin';

  final ImagePicker _picker = ImagePicker();

  late Box _settings;

  final RxBool isUnlocked = false.obs;
  final RxBool hasPin = false.obs;
  final RxBool isLoading = false.obs;
  final RxList<File> files = <File>[].obs;
  final RxString errorMessage = ''.obs;

  Directory? _vaultDir;

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    isLoading.value = true;
    try {
      _settings = Hive.isBoxOpen(_boxName)
          ? Hive.box(_boxName)
          : await Hive.openBox(_boxName);
      hasPin.value = (_settings.get(_pinKey) as String?)?.isNotEmpty == true;

      final docs = await getApplicationDocumentsDirectory();
      _vaultDir = Directory(p.join(docs.path, 'vault'));
      if (!await _vaultDir!.exists()) {
        await _vaultDir!.create(recursive: true);
      }
    } catch (e) {
      errorMessage.value = 'Failed to initialize vault: $e';
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> setPin(String pin) async {
    final trimmed = pin.trim();
    if (trimmed.length < 4) {
      errorMessage.value = 'PIN must be at least 4 digits';
      return false;
    }
    await _settings.put(_pinKey, trimmed);
    hasPin.value = true;
    isUnlocked.value = true;
    errorMessage.value = '';
    await loadFiles();
    return true;
  }

  Future<bool> unlock(String pin) async {
    final stored = _settings.get(_pinKey) as String?;
    if (stored == null || stored.isEmpty) {
      errorMessage.value = 'No PIN set';
      return false;
    }
    if (pin.trim() != stored) {
      errorMessage.value = 'Incorrect PIN';
      return false;
    }
    isUnlocked.value = true;
    errorMessage.value = '';
    await loadFiles();
    return true;
  }

  void lock() {
    isUnlocked.value = false;
  }

  Future<void> loadFiles() async {
    if (_vaultDir == null) return;
    try {
      if (!await _vaultDir!.exists()) {
        await _vaultDir!.create(recursive: true);
      }
      final listed = _vaultDir!
          .listSync()
          .whereType<File>()
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      files.assignAll(listed);
    } catch (e) {
      errorMessage.value = 'Failed to list vault files: $e';
    }
  }

  Future<void> importFromGallery() => importMultipleImages();

  Future<void> importMultipleImages() async {
    try {
      final picked = await _picker.pickMultiImage();
      if (picked.isEmpty) return;
      for (final x in picked) {
        await importFromPath(x.path, silent: picked.length > 1);
      }
      if (picked.length > 1) {
        Get.snackbar('Private Vault', '${picked.length} photos imported');
      }
    } catch (e) {
      errorMessage.value = 'Import failed: $e';
      Get.snackbar('Private Vault', 'Could not import photos');
    }
  }

  Future<void> importVideoFromGallery() async {
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery);
      if (picked == null) return;
      await importFromPath(picked.path);
    } catch (e) {
      errorMessage.value = 'Video import failed: $e';
      Get.snackbar('Private Vault', 'Could not import video');
    }
  }

  Future<void> importFromCamera() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.camera);
      if (picked == null) return;
      await importFromPath(picked.path);
    } catch (e) {
      errorMessage.value = 'Camera import failed: $e';
      Get.snackbar('Private Vault', 'Could not capture image');
    }
  }

  Future<void> importFromPath(
    String sourcePath, {
    bool silent = false,
  }) async {
    if (_vaultDir == null) return;
    final source = File(sourcePath);
    if (!await source.exists()) {
      if (!silent) Get.snackbar('Private Vault', 'File not found');
      return;
    }
    final name =
        '${DateTime.now().millisecondsSinceEpoch}_${p.basename(sourcePath)}';
    final dest = File(p.join(_vaultDir!.path, name));
    await source.copy(dest.path);
    await loadFiles();
    if (!silent) Get.snackbar('Private Vault', 'Media saved to vault');
  }

  bool isImageFile(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.heic') ||
        lower.endsWith('.bmp');
  }

  bool isVideoFile(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.webm') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.3gp');
  }

  void previewMedia(File file) {
    if (!file.existsSync()) {
      Get.snackbar('Private Vault', 'File not found');
      return;
    }
    final name = p.basename(file.path);
    final isImg = isImageFile(name);
    final isVid = isVideoFile(name);

    final model = VideoModel(
      url: '',
      title: displayTitle(name),
      thumbnailUrl: '',
      savePath: file.path,
      downloadDate: file.lastModifiedSync(),
      mediaType: isImg ? 'image' : (isVid ? 'video' : 'file'),
      platform: 'Private Vault',
    );

    if (isImg) {
      Get.to(() => ImageViewerScreen(media: model));
      return;
    }
    if (isVid) {
      Get.to(() => VideoPlayerScreen(video: model));
      return;
    }
    shareFile(file);
  }

  Future<void> downloadToGallery(File file) async {
    if (!await file.exists()) {
      Get.snackbar('Private Vault', 'File not found');
      return;
    }
    final isImg = isImageFile(file.path);
    final isVid = isVideoFile(file.path);

    isLoading.value = true;
    try {
      bool? saved;
      if (isImg) {
        try {
          saved = await GallerySaver.saveImage(file.path, albumName: 'ToolMate')
              .timeout(const Duration(seconds: 6));
        } catch (_) {}
      } else if (isVid) {
        try {
          saved = await GallerySaver.saveVideo(file.path, albumName: 'ToolMate')
              .timeout(const Duration(seconds: 10));
        } catch (_) {}
      }

      if (saved == true) {
        Get.snackbar(
          'Saved to Gallery',
          '${displayTitle(p.basename(file.path))} exported to ToolMate album',
        );
        return;
      }

      // Fallback export copy to app documents exports folder
      final docs = await getApplicationDocumentsDirectory();
      final exportDir = Directory(p.join(docs.path, 'vault_exports'));
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }
      final dest = File(p.join(exportDir.path, p.basename(file.path)));
      await file.copy(dest.path);
      Get.snackbar(
        'Exported',
        'Saved copy to ${dest.path}',
      );
    } catch (e) {
      Get.snackbar('Private Vault', 'Download failed: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> shareFile(File file) async {
    if (!await file.exists()) {
      Get.snackbar('Private Vault', 'File not found');
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: displayTitle(p.basename(file.path)),
      ),
    );
  }

  String displayTitle(String rawName) {
    final stripped = rawName.replaceFirst(RegExp(r'^\d+_'), '');
    return stripped.isEmpty ? rawName : stripped;
  }

  Future<void> deleteFile(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
      await loadFiles();
    } catch (e) {
      Get.snackbar('Vault', 'Delete failed: $e');
    }
  }

  String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
