import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum ImageOutputFormat { jpg, png }

class ImageToolsController extends GetxController {
  final ImagePicker _picker = ImagePicker();

  final Rx<File?> originalFile = Rx<File?>(null);
  final Rx<File?> compressedFile = Rx<File?>(null);
  final RxInt originalBytes = 0.obs;
  final RxInt compressedBytes = 0.obs;
  final RxInt originalWidth = 0.obs;
  final RxInt originalHeight = 0.obs;
  final RxInt outputWidth = 0.obs;
  final RxInt outputHeight = 0.obs;

  final RxInt quality = 70.obs;
  final RxInt maxWidth = 0.obs; // 0 = original
  final Rx<ImageOutputFormat> outputFormat = ImageOutputFormat.jpg.obs;
  final RxInt rotationQuarterTurns = 0.obs;
  final RxBool flipHorizontal = false.obs;
  final RxBool grayscale = false.obs;

  final RxBool isWorking = false.obs;
  final RxString savedPath = ''.obs;

  Future<void> pickImage({ImageSource source = ImageSource.gallery}) async {
    try {
      final picked = await _picker.pickImage(source: source);
      if (picked == null) return;

      final file = File(picked.path);
      originalFile.value = file;
      originalBytes.value = await file.length();
      compressedFile.value = null;
      compressedBytes.value = 0;
      outputWidth.value = 0;
      outputHeight.value = 0;
      savedPath.value = '';
      rotationQuarterTurns.value = 0;
      flipHorizontal.value = false;
      grayscale.value = false;

      final bytes = await file.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded != null) {
        originalWidth.value = decoded.width;
        originalHeight.value = decoded.height;
      } else {
        originalWidth.value = 0;
        originalHeight.value = 0;
      }
    } catch (e) {
      Get.snackbar('Image Studio', 'Could not pick image: $e');
    }
  }

  void rotateRight() {
    rotationQuarterTurns.value = (rotationQuarterTurns.value + 1) % 4;
  }

  void toggleFlip() => flipHorizontal.value = !flipHorizontal.value;

  void toggleGrayscale() => grayscale.value = !grayscale.value;

  void resetTransforms() {
    rotationQuarterTurns.value = 0;
    flipHorizontal.value = false;
    grayscale.value = false;
    maxWidth.value = 0;
    quality.value = 70;
    outputFormat.value = ImageOutputFormat.jpg;
  }

  Future<void> compress({int? quality}) async {
    final source = originalFile.value;
    if (source == null) {
      Get.snackbar('Image Studio', 'Pick an image first');
      return;
    }

    if (quality != null) {
      this.quality.value = quality.clamp(10, 100);
    }

    isWorking.value = true;
    try {
      final rawBytes = await source.readAsBytes();
      final result = await compute(_processImageIsolate, (
        bytes: rawBytes,
        quality: this.quality.value,
        maxWidth: maxWidth.value,
        isPng: outputFormat.value == ImageOutputFormat.png,
        quarterTurns: rotationQuarterTurns.value,
        flipH: flipHorizontal.value,
        grayscale: grayscale.value,
      ));

      if (result == null) {
        Get.snackbar('Image Studio', 'Unsupported image format');
        return;
      }

      compressedBytes.value = result.encoded.length;
      outputWidth.value = result.width;
      outputHeight.value = result.height;

      final ext = outputFormat.value == ImageOutputFormat.png ? 'png' : 'jpg';
      final temp = await getTemporaryDirectory();
      final out = File(
        p.join(
          temp.path,
          'toolmate_studio_${DateTime.now().millisecondsSinceEpoch}.$ext',
        ),
      );
      await out.writeAsBytes(result.encoded, flush: true);
      compressedFile.value = out;
      savedPath.value = '';
    } catch (e) {
      Get.snackbar('Image Studio', 'Processing failed: $e');
    } finally {
      isWorking.value = false;
    }
  }

  Future<void> shareResult() async {
    final file = compressedFile.value ?? originalFile.value;
    if (file == null) {
      Get.snackbar('Image Studio', 'Nothing to share');
      return;
    }
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'Edited with Toolmate Image Studio'),
    );
  }

  Future<void> saveResult() async {
    final file = compressedFile.value ?? originalFile.value;
    if (file == null) {
      Get.snackbar('Image Studio', 'Nothing to save');
      return;
    }

    isWorking.value = true;
    try {
      bool? saved;
      try {
        saved = await GallerySaver.saveImage(file.path, albumName: 'ToolMate')
            .timeout(const Duration(seconds: 6));
      } catch (_) {
        saved = null;
      }

      if (saved == true) {
        savedPath.value = 'Saved to ToolMate gallery';
        Get.snackbar('Image Studio', 'Saved to gallery');
        return;
      }

      final ext = outputFormat.value == ImageOutputFormat.png ? 'png' : 'jpg';
      final docs = await getApplicationDocumentsDirectory();
      final destDir = Directory(p.join(docs.path, 'image_tools'));
      if (!await destDir.exists()) {
        await destDir.create(recursive: true);
      }
      final dest = File(
        p.join(
          destDir.path,
          'studio_${DateTime.now().millisecondsSinceEpoch}.$ext',
        ),
      );
      await file.copy(dest.path);
      savedPath.value = dest.path;
      Get.snackbar('Image Studio', 'Saved to app folder');
    } catch (e) {
      Get.snackbar('Image Studio', 'Save failed: $e');
    } finally {
      isWorking.value = false;
    }
  }

  String formatSize(int bytes) {
    if (bytes <= 0) return '—';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  double get savingsPercent {
    if (originalBytes.value <= 0 || compressedBytes.value <= 0) return 0;
    final saved = originalBytes.value - compressedBytes.value;
    if (saved <= 0) return 0;
    return (saved / originalBytes.value) * 100;
  }
}

({Uint8List encoded, int width, int height})? _processImageIsolate(
  ({
    Uint8List bytes,
    int quality,
    int maxWidth,
    bool isPng,
    int quarterTurns,
    bool flipH,
    bool grayscale,
  }) args,
) {
  var decoded = img.decodeImage(args.bytes);
  if (decoded == null) return null;

  if (args.quarterTurns % 4 != 0) {
    decoded = img.copyRotate(decoded, angle: (args.quarterTurns % 4) * 90);
  }
  if (args.flipH) {
    decoded = img.flipHorizontal(decoded);
  }
  if (args.grayscale) {
    decoded = img.grayscale(decoded);
  }
  if (args.maxWidth > 0 && decoded.width > args.maxWidth) {
    decoded = img.copyResize(decoded, width: args.maxWidth);
  }

  final encoded = args.isPng
      ? Uint8List.fromList(img.encodePng(decoded, level: 6))
      : Uint8List.fromList(img.encodeJpg(decoded, quality: args.quality));

  return (encoded: encoded, width: decoded.width, height: decoded.height);
}
