import 'dart:io';
import 'dart:typed_data';

import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_thumbnail_gen/video_thumbnail_gen.dart';

class ExtractedVideoFrame {
  final int timeMs;
  final Uint8List bytes;

  const ExtractedVideoFrame({required this.timeMs, required this.bytes});

  String get timeLabel {
    final sec = (timeMs / 1000).toStringAsFixed(timeMs % 1000 == 0 ? 0 : 1);
    return '${sec}s';
  }
}

class VideoFrameStudioController extends GetxController {
  final ImagePicker _picker = ImagePicker();

  final Rx<File?> videoFile = Rx<File?>(null);
  final RxString videoName = ''.obs;
  final RxInt videoBytes = 0.obs;
  final RxDouble targetSeconds = 2.0.obs;
  final RxBool isWorking = false.obs;
  final RxList<ExtractedVideoFrame> frames = <ExtractedVideoFrame>[].obs;

  Future<void> pickVideo() async {
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery);
      if (picked == null) return;
      final file = File(picked.path);
      videoFile.value = file;
      videoName.value = p.basename(file.path);
      videoBytes.value = await file.length();
      frames.clear();
      await extractSingleFrame();
    } catch (e) {
      Get.snackbar('Frame Studio', 'Could not pick video: $e');
    }
  }

  Future<void> extractSingleFrame([double? seconds]) async {
    final file = videoFile.value;
    if (file == null) {
      Get.snackbar('Frame Studio', 'Pick a video first');
      return;
    }
    if (seconds != null) {
      targetSeconds.value = seconds.clamp(0.0, 120.0);
    }

    isWorking.value = true;
    try {
      final timeMs = (targetSeconds.value * 1000).round();
      final bytes = await VideoThumbnail.thumbnailData(
        video: file.path,
        imageFormat: ImageFormat.JPEG,
        timeMs: timeMs,
        maxWidth: 1280,
        quality: 92,
      );
      if (bytes == null) {
        Get.snackbar('Frame Studio', 'No frame available at ${targetSeconds.value.toStringAsFixed(1)}s');
        return;
      }
      frames.insert(0, ExtractedVideoFrame(timeMs: timeMs, bytes: bytes));
    } catch (e) {
      Get.snackbar('Frame Studio', 'Frame extraction failed: $e');
    } finally {
      isWorking.value = false;
    }
  }

  Future<void> extractBurstFrames() async {
    final file = videoFile.value;
    if (file == null) {
      Get.snackbar('Frame Studio', 'Pick a video first');
      return;
    }

    isWorking.value = true;
    try {
      const timestampsMs = [0, 2000, 5000, 10000, 15000];
      final results = <ExtractedVideoFrame>[];
      for (final ms in timestampsMs) {
        final bytes = await VideoThumbnail.thumbnailData(
          video: file.path,
          imageFormat: ImageFormat.JPEG,
          timeMs: ms,
          maxWidth: 1080,
          quality: 88,
        );
        if (bytes != null) {
          results.add(ExtractedVideoFrame(timeMs: ms, bytes: bytes));
        }
      }
      if (results.isEmpty) {
        Get.snackbar('Frame Studio', 'Could not extract frames from video');
        return;
      }
      frames.assignAll(results);
    } catch (e) {
      Get.snackbar('Frame Studio', 'Burst extraction failed: $e');
    } finally {
      isWorking.value = false;
    }
  }

  Future<File> _writeTempFrame(ExtractedVideoFrame frame) async {
    final temp = await getTemporaryDirectory();
    final out = File(
      p.join(
        temp.path,
        'toolmate_frame_${frame.timeMs}_${DateTime.now().millisecondsSinceEpoch}.jpg',
      ),
    );
    await out.writeAsBytes(frame.bytes, flush: true);
    return out;
  }

  Future<void> saveFrame(ExtractedVideoFrame frame) async {
    try {
      final file = await _writeTempFrame(frame);
      bool? saved;
      try {
        saved = await GallerySaver.saveImage(file.path, albumName: 'ToolMate')
            .timeout(const Duration(seconds: 6));
      } catch (_) {}

      if (saved == true) {
        Get.snackbar('Frame Studio', 'Saved ${frame.timeLabel} frame to Gallery');
        return;
      }
      final docs = await getApplicationDocumentsDirectory();
      final outDir = Directory(p.join(docs.path, 'video_frames'));
      if (!await outDir.exists()) {
        await outDir.create(recursive: true);
      }
      final dest = File(p.join(outDir.path, p.basename(file.path)));
      await file.copy(dest.path);
      Get.snackbar('Frame Studio', 'Saved frame to app folder');
    } catch (e) {
      Get.snackbar('Frame Studio', 'Save failed: $e');
    }
  }

  Future<void> shareFrame(ExtractedVideoFrame frame) async {
    final file = await _writeTempFrame(frame);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Video snapshot at ${frame.timeLabel} • Toolmate',
      ),
    );
  }

  String formatSize(int bytes) {
    if (bytes <= 0) return '—';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
