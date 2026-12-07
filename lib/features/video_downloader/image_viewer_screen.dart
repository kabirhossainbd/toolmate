import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'video_model.dart';

class ImageViewerScreen extends StatelessWidget {
  final VideoModel media;

  const ImageViewerScreen({super.key, required this.media});

  Future<void> _saveToGallery(File file) async {
    try {
      final saved = await GallerySaver.saveImage(file.path, albumName: 'ToolMate')
          .timeout(const Duration(seconds: 6));
      Get.snackbar(
        saved == true ? 'Saved' : 'Info',
        saved == true ? 'Saved image to Gallery' : 'Image is already saved locally',
      );
    } catch (_) {
      Get.snackbar('Info', 'Could not export image to Gallery');
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = File(media.savePath);
    final exists = file.existsSync();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: Text(
          media.title,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (exists) ...[
            IconButton(
              tooltip: 'Download to Gallery',
              icon: const Icon(Icons.download_rounded, color: Colors.white),
              onPressed: () => _saveToGallery(file),
            ),
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share_rounded, color: Colors.white),
              onPressed: () => SharePlus.instance.share(
                ShareParams(files: [XFile(file.path)], text: media.title),
              ),
            ),
          ],
        ],
      ),
      body: Center(
        child: exists
            ? InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image.file(
                  file,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const _MissingMedia(
                    message: 'Could not load image',
                  ),
                ),
              )
            : media.thumbnailUrl.isNotEmpty
                ? InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4,
                    child: Image.network(
                      media.thumbnailUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const _MissingMedia(
                        message: 'Image file not found',
                      ),
                    ),
                  )
                : const _MissingMedia(message: 'Image file not found'),
      ),
    );
  }
}

class _MissingMedia extends StatelessWidget {
  final String message;
  const _MissingMedia({required this.message});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 64),
        const SizedBox(height: 12),
        Text(message, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}
