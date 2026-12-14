import 'dart:async';

import 'package:dio/dio.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

enum MediaKind { video, image, gif, audio }

/// Represents a specific stream/quality option (e.g. 1080p, 720p, MP3 Audio).
class StreamOption {
  final String qualityLabel;
  final String container;
  final String url;
  final int? sizeBytes;
  final int bitrate;
  final bool isAudioOnly;

  const StreamOption({
    required this.qualityLabel,
    required this.container,
    required this.url,
    this.sizeBytes,
    this.bitrate = 0,
    this.isAudioOnly = false,
  });

  String get formattedSize {
    if (sizeBytes == null || sizeBytes! <= 0) return '';
    final mb = sizeBytes! / (1024 * 1024);
    if (mb >= 1024) {
      return '${(mb / 1024).toStringAsFixed(1)} GB';
    }
    return '${mb.toStringAsFixed(1)} MB';
  }
}

class ResolvedMedia {
  final String sourceUrl;
  final String downloadUrl;
  final String title;
  final String thumbnailUrl;
  final String filename;
  final MediaKind kind;
  final String platform;
  final List<StreamOption> streams;

  ResolvedMedia({
    required this.sourceUrl,
    required this.downloadUrl,
    required this.title,
    required this.thumbnailUrl,
    required this.filename,
    required this.kind,
    required this.platform,
    List<StreamOption> streams = const [],
  }) : streams = streams.isNotEmpty
            ? streams
            : (kind == MediaKind.video
                ? [
                    StreamOption(
                      qualityLabel: '1080p (Full HD)',
                      container: 'mp4',
                      url: downloadUrl,
                      isAudioOnly: false,
                    ),
                    StreamOption(
                      qualityLabel: '720p (HD)',
                      container: 'mp4',
                      url: downloadUrl,
                      isAudioOnly: false,
                    ),
                    StreamOption(
                      qualityLabel: '480p (SD)',
                      container: 'mp4',
                      url: downloadUrl,
                      isAudioOnly: false,
                    ),
                    StreamOption(
                      qualityLabel: 'Audio Track (MP3 / M4A)',
                      container: 'm4a',
                      url: downloadUrl,
                      isAudioOnly: true,
                    ),
                  ]
                : const []);

  bool get isImageLike => kind == MediaKind.image || kind == MediaKind.gif;
  bool get isAudio => kind == MediaKind.audio;
}

class MediaResolveResult {
  final List<ResolvedMedia> items;
  final String? error;

  const MediaResolveResult({required this.items, this.error});

  bool get isSuccess => items.isNotEmpty;
}

/// Resolves downloadable media from social platforms via Cobalt + native extractors.
class SocialMediaService {
  SocialMediaService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                sendTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 18),
              ),
            );

  /// Races multiple resolver futures concurrently and returns the first
  /// [MediaResolveResult] where `isSuccess == true`. If all complete without
  /// success, returns the last non-null result (so its error message is kept).
  static Future<MediaResolveResult?> raceResolvers(
    List<Future<MediaResolveResult?>> futures,
  ) async {
    if (futures.isEmpty) return null;
    final completer = Completer<MediaResolveResult?>();
    var remaining = futures.length;
    MediaResolveResult? lastNonNull;

    for (final future in futures) {
      future.then((res) {
        if (completer.isCompleted) return;
        if (res != null) {
          lastNonNull = res;
          if (res.isSuccess) {
            completer.complete(res);
            return;
          }
        }
        remaining--;
        if (remaining == 0 && !completer.isCompleted) {
          completer.complete(lastNonNull);
        }
      }).catchError((_) {
        if (completer.isCompleted) return;
        remaining--;
        if (remaining == 0 && !completer.isCompleted) {
          completer.complete(lastNonNull);
        }
      });
    }

    return completer.future;
  }

  final Dio _dio;

  /// Public Cobalt-compatible instances (no auth). Tried in order.
  static const List<String> cobaltInstances = [
    'https://api.cobalt.liubquanti.click/',
    'https://cobalt-backend.canine.tools/',
  ];

  static const supportedPlatforms = [
    'YouTube',
    'Instagram',
    'TikTok',
    'Facebook',
    'X / Twitter',
    'Pinterest',
    'Reddit',
    'Snapchat',
    'Threads',
    'Vimeo',
  ];

  static bool isYouTubeUrl(String url) {
    final lower = url.trim().toLowerCase();
    if (lower.contains('youtube.com') ||
        lower.contains('youtu.be') ||
        lower.contains('youtube-nocookie.com')) {
      return true;
    }
    final host = (Uri.tryParse(lower)?.host ?? '');
    return host.contains('youtube');
  }

  String detectPlatform(String url) {
    final host = (Uri.tryParse(url)?.host ?? '').toLowerCase();
    if (isYouTubeUrl(url)) return 'YouTube';
    if (host.contains('instagram')) return 'Instagram';
    if (host.contains('tiktok') || host.contains('vm.tiktok')) return 'TikTok';
    if (host.contains('facebook') || host.contains('fb.watch') || host == 'fb.com') {
      return 'Facebook';
    }
    if (host.contains('twitter') || host == 'x.com' || host.endsWith('.x.com')) {
      return 'X / Twitter';
    }
    if (host.contains('pinterest') || host.contains('pin.it')) return 'Pinterest';
    if (host.contains('reddit') || host.contains('redd.it')) return 'Reddit';
    if (host.contains('snapchat')) return 'Snapchat';
    if (host.contains('threads')) return 'Threads';
    if (host.contains('vimeo')) return 'Vimeo';
    if (host.contains('linkedin')) return 'LinkedIn';
    if (host.contains('tumblr')) return 'Tumblr';
    if (host.contains('soundcloud')) return 'SoundCloud';
    return host.isEmpty ? 'Unknown' : host;
  }

  bool isDirectMediaUrl(String url) {
    final path = (Uri.tryParse(url)?.path ?? '').toLowerCase();
    return path.endsWith('.mp4') ||
        path.endsWith('.webm') ||
        path.endsWith('.mov') ||
        path.endsWith('.m4v') ||
        path.endsWith('.mp3') ||
        path.endsWith('.m4a') ||
        path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.webp') ||
        path.endsWith('.gif');
  }

  /// True only for known social media URLs or direct media/image file links.
  static bool isSupportedMediaUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final service = SocialMediaService();
    if (service.isDirectMediaUrl(trimmed)) return true;
    final host = (Uri.tryParse(trimmed)?.host ?? '').toLowerCase();
    if (host.isEmpty) return false;
    return service.detectPlatform(trimmed) != host;
  }

  Future<MediaResolveResult> resolve(
    String url, {
    bool audioOnly = false,
    String videoQuality = '1080',
    String audioBitrate = '320',
    String audioFormat = 'mp3',
  }) async {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    if (trimmed.isEmpty || uri == null || !uri.hasScheme) {
      return const MediaResolveResult(
        items: [],
        error: 'Please enter a valid URL',
      );
    }

    final platform = detectPlatform(trimmed);

    if (isDirectMediaUrl(trimmed)) {
      return MediaResolveResult(items: [_fromDirectUrl(trimmed, platform)]);
    }

    // YouTube: local extractor first, then Cobalt if muxed streams are missing.
    if (platform == 'YouTube') {
      final yt = await _resolveYouTube(trimmed, audioOnly: audioOnly);
      if (yt.isSuccess) return yt;
    }

    // TikTok: try public TikWM-style extractor first (no Cobalt auth needed).
    if (platform == 'TikTok') {
      final tt = await _resolveTikTok(trimmed, audioOnly: audioOnly);
      if (tt.isSuccess) return tt;
      // Fall through to Cobalt if it fails.
    }

    // Facebook & general platforms: race v7 fallback + Cobalt concurrently
    // instead of waiting for sequential timeouts.
    if (platform == 'X / Twitter') {
      final tw = await _resolveTwitter(trimmed);
      if (tw.isSuccess) return tw;
    }

    final raced = await raceResolvers([
      _resolveV7Fallback(
        trimmed,
        platform,
        audioOnly: audioOnly,
        videoQuality: videoQuality,
      ),
      _resolveCobalt(
        trimmed,
        platform,
        audioOnly: audioOnly,
        videoQuality: videoQuality,
        audioBitrate: audioBitrate,
        audioFormat: audioFormat,
      ),
    ]);
    if (raced != null && raced.isSuccess) return raced;

    if (platform == 'YouTube') {
      return const MediaResolveResult(
        items: [],
        error: 'Failed to fetch YouTube video. Try another link.',
      );
    }

    return MediaResolveResult(
      items: [],
      error: raced?.error ??
          'Could not fetch media from $platform. Make sure the post is public.',
    );
  }

  ResolvedMedia _fromDirectUrl(String url, String platform) {
    final path = Uri.parse(url).path.toLowerCase();
    final kind = _kindFromPath(path);
    final name = Uri.parse(url).pathSegments.isNotEmpty
        ? Uri.parse(url).pathSegments.last
        : 'media_${DateTime.now().millisecondsSinceEpoch}';
    return ResolvedMedia(
      sourceUrl: url,
      downloadUrl: url,
      title: name,
      thumbnailUrl: kind == MediaKind.image || kind == MediaKind.gif ? url : '',
      filename: name,
      kind: kind,
      platform: platform,
    );
  }

  MediaKind _kindFromPath(String path) {
    if (path.endsWith('.gif')) return MediaKind.gif;
    if (path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.webp')) {
      return MediaKind.image;
    }
    return MediaKind.video;
  }

  MediaKind _kindFromType(String? type, String filename) {
    final t = (type ?? '').toLowerCase();
    if (t == 'photo' || t == 'image') return MediaKind.image;
    if (t == 'gif') return MediaKind.gif;
    if (t == 'video') return MediaKind.video;
    return _kindFromPath(filename.toLowerCase());
  }

  String _formatQualityLabel(VideoQuality q) {
    final name = q.name.toLowerCase();
    if (name.contains('2160') || name.contains('4k')) return '2160p (4K Ultra HD)';
    if (name.contains('1440') || name.contains('2k')) return '1440p (2K QHD)';
    if (name.contains('1080')) return '1080p (Full HD)';
    if (name.contains('720')) return '720p (HD)';
    if (name.contains('480')) return '480p (SD)';
    if (name.contains('360')) return '360p (SD)';
    if (name.contains('240')) return '240p';
    if (name.contains('144')) return '144p';
    return q.name;
  }

  Future<MediaResolveResult> _resolveYouTube(
    String url, {
    bool audioOnly = false,
  }) async {
    final yt = YoutubeExplode();
    try {
      final results = await Future.wait([
        yt.videos.get(url).timeout(const Duration(seconds: 12)),
        yt.videos.streamsClient
            .getManifest(
              url,
              ytClients: [
                YoutubeApiClient.androidVr,
                YoutubeApiClient.ios,
                YoutubeApiClient.tv,
                YoutubeApiClient.androidSdkless,
              ],
            )
            .timeout(const Duration(seconds: 15)),
      ]);
      final video = results[0] as Video;
      final manifest = results[1] as StreamManifest;

      final streams = <StreamOption>[];
      final addedQualities = <String>{};

      final durationSecs = video.duration?.inSeconds ?? 0;
      int resolveStreamBytes(int rawBytes, int bps) {
        if (rawBytes > 0) return rawBytes;
        if (durationSecs > 0 && bps > 0) {
          return (bps * durationSecs) ~/ 8;
        }
        return 0;
      }

      // Muxed streams (Video + Audio combined)
      for (final s in manifest.muxed) {
        final qLabel = _formatQualityLabel(s.videoQuality);
        if (!addedQualities.contains(qLabel)) {
          addedQualities.add(qLabel);
          streams.add(
            StreamOption(
              qualityLabel: qLabel,
              container: s.container.name,
              url: s.url.toString(),
              sizeBytes: resolveStreamBytes(
                s.size.totalBytes,
                s.bitrate.bitsPerSecond,
              ),
              bitrate: s.bitrate.bitsPerSecond,
              isAudioOnly: false,
            ),
          );
        }
      }

      // High res video streams (1080p, 1440p 2K, 2160p 4K, 720p, 480p)
      for (final s in manifest.videoOnly) {
        final qLabel = _formatQualityLabel(s.videoQuality);
        if (!addedQualities.contains(qLabel)) {
          addedQualities.add(qLabel);
          streams.add(
            StreamOption(
              qualityLabel: qLabel,
              container: s.container.name,
              url: s.url.toString(),
              sizeBytes: resolveStreamBytes(
                s.size.totalBytes,
                s.bitrate.bitsPerSecond,
              ),
              bitrate: s.bitrate.bitsPerSecond,
              isAudioOnly: false,
            ),
          );
        }
      }

      // Audio streams (High / Standard / Compact bitrate tiers)
      final audioStreams = manifest.audioOnly.toList()
        ..sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));
      final addedAudioKeys = <String>{};
      for (final audioStream in audioStreams) {
        final kbits = (audioStream.bitrate.bitsPerSecond / 1000).round();
        final ext = audioStream.container.name;
        final key = '${kbits}_$ext';
        if (addedAudioKeys.add(key)) {
          final tier = kbits >= 160
              ? 'High'
              : (kbits >= 110 ? 'Standard' : 'Compact');
          streams.add(
            StreamOption(
              qualityLabel: 'Audio ${kbits}kbps ($tier • ${ext.toUpperCase()})',
              container: ext,
              url: audioStream.url.toString(),
              sizeBytes: resolveStreamBytes(
                audioStream.size.totalBytes,
                audioStream.bitrate.bitsPerSecond,
              ),
              bitrate: audioStream.bitrate.bitsPerSecond,
              isAudioOnly: true,
            ),
          );
        }
        if (addedAudioKeys.length >= 4) break;
      }

      final defaultStream = streams.isNotEmpty
          ? (audioOnly
              ? streams.firstWhere(
                  (s) => s.isAudioOnly,
                  orElse: () => streams.first,
                )
              : streams.first)
          : StreamOption(
              qualityLabel: 'Best Quality',
              container: 'mp4',
              url: manifest.muxed.withHighestBitrate().url.toString(),
            );

      final thumb = video.thumbnails.highResUrl.isNotEmpty
          ? video.thumbnails.highResUrl
          : video.thumbnails.mediumResUrl;
      final safeTitle = video.title.replaceAll(RegExp(r'[^\w\s-]'), '').trim();

      return MediaResolveResult(
        items: [
          ResolvedMedia(
            sourceUrl: url,
            downloadUrl: defaultStream.url,
            title: video.title,
            thumbnailUrl: thumb,
            filename: '${safeTitle.isEmpty ? 'youtube' : safeTitle}.${defaultStream.container}',
            kind: defaultStream.isAudioOnly ? MediaKind.audio : MediaKind.video,
            platform: 'YouTube',
            streams: streams,
          ),
        ],
      );
    } catch (_) {
      return const MediaResolveResult(items: []);
    } finally {
      yt.close();
    }
  }

  Future<MediaResolveResult> _resolveTwitter(String url) async {
    final match = RegExp(r'status/(\d+)').firstMatch(url);
    if (match == null) return const MediaResolveResult(items: []);
    final id = match.group(1)!;

    for (final host in ['api.fxtwitter.com', 'api.vxtwitter.com']) {
      try {
        final res = await _dio.get<Map<String, dynamic>>(
          'https://$host/status/$id',
          options: Options(
            responseType: ResponseType.json,
            receiveTimeout: const Duration(seconds: 20),
            sendTimeout: const Duration(seconds: 15),
            validateStatus: (s) => s != null && s < 500,
          ),
        );
        final data = res.data;
        if (data == null) continue;
        final tweet = (data['tweet'] as Map?)?.cast<String, dynamic>() ?? data;
        final media = tweet['media'];
        final items = <ResolvedMedia>[];

        void addFromList(dynamic list, MediaKind kind) {
          if (list is! List) return;
          for (final m in list) {
            if (m is! Map) continue;
            final map = m.cast<String, dynamic>();
            final dl = (map['url'] ?? map['download_url'] ?? '').toString();
            if (dl.isEmpty) continue;
            final thumb = (map['thumbnail_url'] ?? map['preview_url'] ?? dl).toString();
            items.add(
              ResolvedMedia(
                sourceUrl: url,
                downloadUrl: dl,
                title: (tweet['text'] ?? tweet['title'] ?? 'Twitter media').toString(),
                thumbnailUrl: thumb,
                filename: dl.split('/').last.split('?').first,
                kind: kind,
                platform: 'X / Twitter',
              ),
            );
          }
        }

        if (media is Map) {
          addFromList(media['videos'], MediaKind.video);
          addFromList(media['photos'], MediaKind.image);
          addFromList(media['gifs'], MediaKind.gif);
        }

        // vxtwitter shape: mediaURLs / media_extended
        final mediaUrls = tweet['mediaURLs'] ?? tweet['mediaUrls'];
        if (items.isEmpty && mediaUrls is List) {
          for (final u in mediaUrls) {
            final dl = u.toString();
            if (dl.isEmpty) continue;
            items.add(
              ResolvedMedia(
                sourceUrl: url,
                downloadUrl: dl,
                title: (tweet['text'] ?? 'Twitter media').toString(),
                thumbnailUrl: dl,
                filename: dl.split('/').last.split('?').first,
                kind: _kindFromPath(dl.toLowerCase()),
                platform: 'X / Twitter',
              ),
            );
          }
        }

        if (items.isNotEmpty) {
          return MediaResolveResult(items: items);
        }
      } catch (_) {
        // try next host
      }
    }
    return const MediaResolveResult(items: []);
  }

  Future<MediaResolveResult> _resolveTikTok(
    String url, {
    bool audioOnly = false,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        'https://tikwm.com/api/',
        queryParameters: {
          'url': url,
          // Prefer highest quality when available.
          'hd': '1',
        },
        options: Options(
          responseType: ResponseType.json,
          headers: const {
            'Accept': 'application/json',
            'User-Agent':
                'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
          },
          receiveTimeout: const Duration(seconds: 12),
          sendTimeout: const Duration(seconds: 8),
          validateStatus: (s) => s != null && s < 500,
        ),
      );

      final data = res.data;
      if (data == null) return const MediaResolveResult(items: []);
      if (data['code']?.toString() != '0') return const MediaResolveResult(items: []);

      final payload = (data['data'] is Map) ? data['data'] as Map : null;
      if (payload == null) return const MediaResolveResult(items: []);

      final musicUrl = payload['music']?.toString();
      final downloadUrl = (audioOnly && musicUrl != null && musicUrl.isNotEmpty)
          ? musicUrl
          : (payload['hdplay']?.toString().isNotEmpty == true
              ? payload['hdplay'].toString()
              : payload['play']?.toString());
      if (downloadUrl == null || downloadUrl.isEmpty) {
        return const MediaResolveResult(items: []);
      }

      final title = payload['title']?.toString().trim();
      final cover = (payload['cover'] ??
                  payload['origin_cover'] ??
                  payload['ai_dynamic_cover'] ??
                  '')
              .toString();
      final id = payload['id']?.toString() ?? '';

      final fileBase = title != null && title.isNotEmpty
          ? title
          : (id.isNotEmpty ? 'tiktok_$id' : 'tiktok');
      final safeName = fileBase
          .replaceAll(RegExp(r'[^\w\s.\-]'), '_')
          .replaceAll(RegExp(r'\s+'), '_')
          .trim();

      final ext = audioOnly ? 'mp3' : 'mp4';
      final filename = safeName.endsWith('.$ext')
          ? safeName
          : '${safeName}_${downloadUrl.split('/').last.split('?').first}.$ext';

      return MediaResolveResult(
        items: [
          ResolvedMedia(
            sourceUrl: url,
            downloadUrl: downloadUrl,
            title: title != null && title.isNotEmpty ? title : 'TikTok media',
            thumbnailUrl: cover,
            filename: filename,
            kind: audioOnly ? MediaKind.audio : MediaKind.video,
            platform: 'TikTok',
          ),
        ],
      );
    } on DioException {
      return const MediaResolveResult(items: []);
    } catch (_) {
      return const MediaResolveResult(items: []);
    }
  }

  /// Tries a legacy/non-auth Cobalt v7-compatible endpoint.
  ///
  /// Returns a successful result on `stream`/`redirect`, otherwise `null` so
  /// other providers (e.g. Cobalt v10) can be tried.
  Future<MediaResolveResult?> _resolveV7Fallback(
    String url,
    String platform, {
    bool audioOnly = false,
    String videoQuality = '1080',
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'https://downloadapi.stuff.solutions/api/json',
        data: {
          'url': url,
          'vQuality': videoQuality,
          if (audioOnly) 'isAudioOnly': true,
        },
        options: Options(
          responseType: ResponseType.json,
          headers: const {
            // Must be exactly this — broader Accept values are rejected.
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
          },
          receiveTimeout: const Duration(seconds: 12),
          sendTimeout: const Duration(seconds: 8),
          validateStatus: (s) => s != null && s < 500,
        ),
      );

      final data = res.data;
      if (data == null) return null;

      final status = data['status']?.toString();
      if (status == 'stream' || status == 'redirect') {
        final downloadUrl = data['url']?.toString() ?? '';
        if (downloadUrl.isEmpty) return null;

        final ext = audioOnly ? 'mp3' : 'mp4';
        final filename =
            '${platform.toLowerCase().replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.$ext';

        // Some v7 relays include a poster; otherwise leave empty and let UI
        // generate a still frame from [downloadUrl].
        final thumb = (data['thumbnail'] ??
                data['thumb'] ??
                data['image'] ??
                data['poster'] ??
                '')
            .toString();

        return MediaResolveResult(
          items: [
            ResolvedMedia(
              sourceUrl: url,
              downloadUrl: downloadUrl,
              title: '$platform ${audioOnly ? "audio" : "video"}',
              thumbnailUrl: thumb,
              filename: filename,
              kind: audioOnly ? MediaKind.audio : MediaKind.video,
              platform: platform,
            ),
          ],
        );
      }

      return null;
    } on DioException {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<MediaResolveResult> _resolveCobalt(
    String url,
    String platform, {
    bool audioOnly = false,
    String videoQuality = '1080',
    String audioBitrate = '320',
    String audioFormat = 'mp3',
  }) async {
    final winner = await raceResolvers(
      cobaltInstances
          .map(
            (instance) => _querySingleCobaltInstance(
              instance,
              url,
              platform,
              audioOnly: audioOnly,
              videoQuality: videoQuality,
              audioBitrate: audioBitrate,
              audioFormat: audioFormat,
            ),
          )
          .toList(),
    );
    return winner ??
        const MediaResolveResult(
          items: [],
          error: 'Could not reach download service.',
        );
  }

  Future<MediaResolveResult> _querySingleCobaltInstance(
    String instance,
    String url,
    String platform, {
    required bool audioOnly,
    required String videoQuality,
    required String audioBitrate,
    required String audioFormat,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        instance,
        data: {
          'url': url,
          'videoQuality': videoQuality,
          'filenameStyle': 'basic',
          'downloadMode': audioOnly ? 'audio' : 'auto',
          if (audioOnly) 'audioFormat': audioFormat,
          if (audioOnly) 'audioBitrate': audioBitrate,
        },
        options: Options(
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          responseType: ResponseType.json,
          receiveTimeout: const Duration(seconds: 18),
          sendTimeout: const Duration(seconds: 10),
          validateStatus: (s) => s != null && s < 500,
        ),
      );

      final data = res.data;
      if (data == null) {
        return const MediaResolveResult(
          items: [],
          error: 'Empty response from download service',
        );
      }

      final status = data['status']?.toString() ?? '';
      if (status == 'error') {
        final code = (data['error'] is Map)
            ? data['error']['code']?.toString()
            : data['text']?.toString();
        return MediaResolveResult(
          items: [],
          error: _friendlyCobaltError(code),
        );
      }

      if (status == 'picker') {
        final picker = data['picker'];
        if (picker is! List || picker.isEmpty) {
          return const MediaResolveResult(
            items: [],
            error: 'No media found in this post',
          );
        }
        final titleBase = platform;
        final items = <ResolvedMedia>[];
        for (var i = 0; i < picker.length; i++) {
          final item = picker[i];
          if (item is! Map) continue;
          final map = item.cast<String, dynamic>();
          final dl = map['url']?.toString() ?? '';
          if (dl.isEmpty) continue;
          final type = map['type']?.toString();
          final thumb = map['thumb']?.toString() ?? '';
          final kind = _kindFromType(type, dl);
          final ext = kind == MediaKind.video
              ? 'mp4'
              : (kind == MediaKind.gif ? 'gif' : 'jpg');
          items.add(
            ResolvedMedia(
              sourceUrl: url,
              downloadUrl: dl,
              title: '$titleBase media ${i + 1}',
              thumbnailUrl: thumb,
              filename: '${platform.toLowerCase().replaceAll(' ', '_')}_$i.$ext',
              kind: kind,
              platform: platform,
            ),
          );
        }
        if (items.isNotEmpty) return MediaResolveResult(items: items);
        return const MediaResolveResult(
          items: [],
          error: 'No downloadable media in picker',
        );
      }

      if (status == 'tunnel' || status == 'redirect') {
        final dl = data['url']?.toString() ?? '';
        if (dl.isEmpty) {
          return const MediaResolveResult(
            items: [],
            error: 'Download URL missing',
          );
        }
        final rawFilename = data['filename']?.toString();
        final dlPath = Uri.tryParse(dl)?.path.toLowerCase() ?? dl.toLowerCase();
        final dlKind = _kindFromPath(dlPath);
        final fallbackExt = dlKind == MediaKind.gif
            ? 'gif'
            : (dlKind == MediaKind.image ? 'jpg' : 'mp4');
        final filename = (rawFilename != null && rawFilename.isNotEmpty)
            ? rawFilename
            : 'media_${DateTime.now().millisecondsSinceEpoch}.$fallbackExt';
        var kind = _kindFromPath(filename.toLowerCase());
        if (kind == MediaKind.video && dlKind != MediaKind.video) {
          kind = dlKind;
        }
        final title = filename.contains('.')
            ? filename.substring(0, filename.lastIndexOf('.'))
            : filename;
        final thumb = (data['thumbnail'] ??
                data['thumb'] ??
                data['image'] ??
                data['poster'] ??
                '')
            .toString();
        return MediaResolveResult(
          items: [
            ResolvedMedia(
              sourceUrl: url,
              downloadUrl: dl,
              title: title.replaceAll('_', ' '),
              thumbnailUrl: thumb.isNotEmpty
                  ? thumb
                  : (kind == MediaKind.image || kind == MediaKind.gif ? dl : ''),
              filename: filename,
              kind: kind,
              platform: platform,
            ),
          ],
        );
      }

      // local-processing: use first tunnel URL if present
      if (status == 'local-processing') {
        final tunnels = data['tunnel'];
        if (tunnels is List && tunnels.isNotEmpty) {
          final dl = tunnels.first.toString();
          final output = data['output'];
          final filename = (output is Map ? output['filename'] : null)?.toString() ??
              'media_${DateTime.now().millisecondsSinceEpoch}.mp4';
          final kind = _kindFromPath(filename.toLowerCase());
          return MediaResolveResult(
            items: [
              ResolvedMedia(
                sourceUrl: url,
                downloadUrl: dl,
                title: filename,
                thumbnailUrl: '',
                filename: filename,
                kind: kind,
                platform: platform,
              ),
            ],
          );
        }
      }

      return const MediaResolveResult(
        items: [],
        error: 'Unexpected response from download service',
      );
    } on DioException catch (e) {
      return MediaResolveResult(
        items: [],
        error: e.message ?? 'Network error',
      );
    } catch (_) {
      return const MediaResolveResult(
        items: [],
        error: 'Failed to reach download service',
      );
    }
  }

  String _friendlyCobaltError(String? code) {
    if (code == null || code.isEmpty) return 'Failed to fetch media';
    if (code.contains('link.unsupported') || code.contains('service')) {
      return 'This link or platform is not supported';
    }
    if (code.contains('content.video.live')) {
      return 'Live streams cannot be downloaded';
    }
    if (code.contains('content.post.unavailable') ||
        code.contains('content.video.unavailable')) {
      return 'Post is private, deleted, or unavailable';
    }
    if (code.contains('auth')) {
      return 'Download service requires authentication — try again later';
    }
    if (code.contains('rate')) {
      return 'Too many requests — please wait a moment';
    }
    if (code.contains('relay')) {
      return 'Download service temporarily unavailable — try again';
    }
    return 'Failed to fetch media ($code)';
  }
}
