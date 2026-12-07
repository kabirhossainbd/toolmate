import 'package:flutter_test/flutter_test.dart';
import 'package:toolmate/features/video_downloader/social_media_service.dart';
import 'package:toolmate/features/video_downloader/video_downloader_controller.dart';

void main() {
  group('VideoDownloaderController.resolveMediaContainer', () {
    test('uses image extension from filename instead of defaulting to mp4', () {
      final media = ResolvedMedia(
        sourceUrl: 'https://pin.it/example',
        downloadUrl: 'https://i.pinimg.com/originals/aa/bb/cc/sample.jpg',
        title: 'pinterest 910782724690202038',
        thumbnailUrl: 'https://i.pinimg.com/originals/aa/bb/cc/sample.jpg',
        filename: 'pinterest_910782724690202038.jpg',
        kind: MediaKind.image,
        platform: 'Pinterest',
      );

      final ext = VideoDownloaderController.resolveMediaContainer(
        media: media,
        activeStream: null,
        isAudio: false,
        defaultAudioType: 'mp3',
        downloadUrl: media.downloadUrl,
      );

      expect(ext, 'jpg');
    });

    test('infers image extension from downloadUrl query-stripped path', () {
      final media = ResolvedMedia(
        sourceUrl: 'https://example.com/post',
        downloadUrl: 'https://cdn.example.com/assets/photo.webp?width=1080',
        title: 'Sample photo',
        thumbnailUrl: 'https://cdn.example.com/assets/photo.webp?width=1080',
        filename: 'sample_photo',
        kind: MediaKind.image,
        platform: 'Web',
      );

      final ext = VideoDownloaderController.resolveMediaContainer(
        media: media,
        activeStream: null,
        isAudio: false,
        defaultAudioType: 'mp3',
        downloadUrl: media.downloadUrl,
      );

      expect(ext, 'webp');
    });

    test('falls back to gif or jpg when image filename and url omit extension', () {
      final gifMedia = ResolvedMedia(
        sourceUrl: 'https://x.com/i/status/1',
        downloadUrl: 'https://cdn.example.com/media/12345',
        title: 'Looping GIF',
        thumbnailUrl: 'https://cdn.example.com/media/12345',
        filename: 'twitter_gif',
        kind: MediaKind.gif,
        platform: 'X (Twitter)',
      );
      final imgMedia = ResolvedMedia(
        sourceUrl: 'https://x.com/i/status/2',
        downloadUrl: 'https://cdn.example.com/media/67890',
        title: 'Static Photo',
        thumbnailUrl: 'https://cdn.example.com/media/67890',
        filename: 'twitter_photo',
        kind: MediaKind.image,
        platform: 'X (Twitter)',
      );

      expect(
        VideoDownloaderController.resolveMediaContainer(
          media: gifMedia,
          activeStream: null,
          isAudio: false,
          defaultAudioType: 'mp3',
          downloadUrl: gifMedia.downloadUrl,
        ),
        'gif',
      );
      expect(
        VideoDownloaderController.resolveMediaContainer(
          media: imgMedia,
          activeStream: null,
          isAudio: false,
          defaultAudioType: 'mp3',
          downloadUrl: imgMedia.downloadUrl,
        ),
        'jpg',
      );
    });

    test('keeps video and audio container resolution intact', () {
      final videoMedia = ResolvedMedia(
        sourceUrl: 'https://youtube.com/watch?v=123',
        downloadUrl: 'https://cdn.example.com/stream',
        title: 'Clip',
        thumbnailUrl: '',
        filename: 'clip.mp4',
        kind: MediaKind.video,
        platform: 'YouTube',
      );

      expect(
        VideoDownloaderController.resolveMediaContainer(
          media: videoMedia,
          activeStream: null,
          isAudio: false,
          defaultAudioType: 'mp3',
          downloadUrl: videoMedia.downloadUrl,
        ),
        'mp4',
      );
      expect(
        VideoDownloaderController.resolveMediaContainer(
          media: videoMedia,
          activeStream: null,
          isAudio: true,
          defaultAudioType: 'm4a',
          downloadUrl: videoMedia.downloadUrl,
        ),
        'm4a',
      );
    });
  });

  group('VideoDownloaderController.imageExtensionFromContentType', () {
    test('maps image MIME types cleanly and ignores non-image types', () {
      expect(
        VideoDownloaderController.imageExtensionFromContentType('image/jpeg'),
        'jpg',
      );
      expect(
        VideoDownloaderController.imageExtensionFromContentType(
          'image/png; charset=utf-8',
        ),
        'png',
      );
      expect(
        VideoDownloaderController.imageExtensionFromContentType('image/webp'),
        'webp',
      );
      expect(
        VideoDownloaderController.imageExtensionFromContentType('image/gif'),
        'gif',
      );
      expect(
        VideoDownloaderController.imageExtensionFromContentType('video/mp4'),
        isNull,
      );
    });
  });
}
