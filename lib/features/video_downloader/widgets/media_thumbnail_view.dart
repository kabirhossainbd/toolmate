import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:video_thumbnail_gen/video_thumbnail_gen.dart';
import 'downloader_motion_widgets.dart';

/// Renders a reliable media thumbnail for both live link previews and
/// downloaded local files, automatically extracting a video frame via
/// [VideoThumbnail] whenever a poster URL is missing or fails to load.
class MediaThumbnailView extends StatefulWidget {
  final String networkUrl;
  final String videoUrl;
  final String localPath;
  final bool isAudio;
  final bool isImage;
  final Widget fallback;
  final BoxFit fit;
  final int maxWidth;
  final double? width;
  final double? height;

  const MediaThumbnailView({
    super.key,
    required this.networkUrl,
    this.videoUrl = '',
    this.localPath = '',
    this.isAudio = false,
    this.isImage = false,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.maxWidth = 540,
    this.width,
    this.height,
  });

  @override
  State<MediaThumbnailView> createState() => _MediaThumbnailViewState();
}

class _MediaThumbnailViewState extends State<MediaThumbnailView> {
  static const _headers = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
  };

  static final Map<String, Uint8List?> _frameCache = <String, Uint8List?>{};
  static final Map<String, File?> _localFileCache = <String, File?>{};
  static final Map<String, Future<Uint8List?>> _inFlight =
      <String, Future<Uint8List?>>{};

  Uint8List? _extractedBytes;
  File? _existingLocalImage;
  bool _networkFailed = false;
  int _ytFallbackStep = 0;
  bool _isExtracting = false;
  bool _checkingLocal = false;

  @override
  void initState() {
    super.initState();
    _syncFromCache();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant MediaThumbnailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.networkUrl != widget.networkUrl ||
        oldWidget.videoUrl != widget.videoUrl ||
        oldWidget.localPath != widget.localPath ||
        oldWidget.isAudio != widget.isAudio ||
        oldWidget.isImage != widget.isImage) {
      _extractedBytes = null;
      _existingLocalImage = null;
      _networkFailed = false;
      _ytFallbackStep = 0;
      _isExtracting = false;
      _checkingLocal = false;
      _syncFromCache();
      _resolve();
    }
  }

  void _syncFromCache() {
    if (widget.isAudio) return;
    final path = widget.localPath;
    if (path.isNotEmpty) {
      if (widget.isImage) {
        if (_localFileCache.containsKey(path)) {
          _existingLocalImage = _localFileCache[path];
        } else {
          _checkingLocal = true;
        }
        return;
      }
      if (_frameCache.containsKey(path)) {
        _extractedBytes = _frameCache[path];
        return;
      }
      if (_localFileCache.containsKey(path) && _localFileCache[path] == null) {
        // Local file known missing; check network cache fallback next.
      } else {
        _checkingLocal = true;
      }
    }
    final netVideo = widget.videoUrl.trim();
    if (_extractedBytes == null &&
        widget.networkUrl.trim().isEmpty &&
        netVideo.isNotEmpty &&
        _frameCache.containsKey(netVideo)) {
      _extractedBytes = _frameCache[netVideo];
    }
  }

  Future<void> _resolve() async {
    if (widget.isAudio) return;

    if (widget.isImage) {
      if (_existingLocalImage != null) return;
      if (widget.localPath.isNotEmpty) {
        final f = await _resolveLocalFile(widget.localPath);
        if (!mounted) return;
        setState(() {
          _checkingLocal = false;
          _existingLocalImage = f;
        });
        return;
      }
      return;
    }

    // Video: prefer local file frame extraction when downloaded on disk.
    if (_extractedBytes != null) return;
    if (widget.localPath.isNotEmpty) {
      final f = await _resolveLocalFile(widget.localPath);
      if (!mounted) return;
      if (f != null) {
        _checkingLocal = false;
        await _extractFrame(widget.localPath, isLocal: true);
        if (_extractedBytes != null) return;
      } else if (mounted) {
        setState(() => _checkingLocal = false);
      }
    }

    // Preview before download: if no network thumbnail URL, extract from videoUrl.
    if (widget.networkUrl.trim().isEmpty && widget.videoUrl.trim().isNotEmpty) {
      await _extractFrame(widget.videoUrl.trim(), isLocal: false);
    }
  }

  Future<File?> _resolveLocalFile(String path) async {
    if (_localFileCache.containsKey(path)) {
      return _localFileCache[path];
    }
    final f = File(path);
    final exists = await f.exists();
    final resolved = exists ? f : null;
    _localFileCache[path] = resolved;
    return resolved;
  }

  Future<void> _extractFrame(String source, {required bool isLocal}) async {
    if (source.isEmpty) return;
    if (_frameCache.containsKey(source)) {
      if (mounted) {
        setState(() {
          _extractedBytes = _frameCache[source];
          _isExtracting = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() => _isExtracting = true);
    }

    final future = _inFlight.putIfAbsent(source, () async {
      try {
        Uint8List? bytes = await VideoThumbnail.thumbnailData(
          video: source,
          headers: isLocal ? null : _headers,
          imageFormat: ImageFormat.JPEG,
          maxWidth: widget.maxWidth,
          timeMs: 500,
          quality: 75,
        );
        bytes ??= await VideoThumbnail.thumbnailData(
          video: source,
          headers: isLocal ? null : _headers,
          imageFormat: ImageFormat.JPEG,
          maxWidth: widget.maxWidth,
          timeMs: 0,
          quality: 75,
        );
        _frameCache[source] = bytes;
        return bytes;
      } catch (_) {
        _frameCache[source] = null;
        return null;
      } finally {
        _inFlight.remove(source);
      }
    });

    final bytes = await future;
    if (!mounted) return;
    setState(() {
      _extractedBytes = bytes;
      _isExtracting = false;
    });
  }

  String _effectiveNetworkUrl() {
    final raw = widget.networkUrl.trim();
    if (_ytFallbackStep == 1 && raw.contains('maxresdefault.jpg')) {
      return raw.replaceFirst('maxresdefault.jpg', 'hqdefault.jpg');
    }
    if (_ytFallbackStep == 2 && raw.contains('maxresdefault.jpg')) {
      return raw.replaceFirst('maxresdefault.jpg', 'mqdefault.jpg');
    }
    return raw;
  }

  void _onNetworkError() {
    if (_ytFallbackStep < 2 &&
        widget.networkUrl.contains('maxresdefault.jpg')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _ytFallbackStep++);
      });
      return;
    }
    if (!_networkFailed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _networkFailed = true);
        if (!widget.isAudio &&
            !widget.isImage &&
            _extractedBytes == null &&
            widget.videoUrl.trim().isNotEmpty) {
          _extractFrame(widget.videoUrl.trim(), isLocal: false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (widget.isImage && _existingLocalImage != null) {
      content = Image.file(
        _existingLocalImage!,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        cacheWidth: widget.maxWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => widget.fallback,
      );
    } else if (_extractedBytes != null) {
      content = Image.memory(
        _extractedBytes!,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        cacheWidth: widget.maxWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => widget.fallback,
      );
    } else if (_checkingLocal) {
      content = widget.fallback;
    } else {
      final url = _effectiveNetworkUrl();
      if (url.isNotEmpty && !_networkFailed) {
        content = Image.network(
          url,
          headers: _headers,
          fit: widget.fit,
          width: widget.width,
          height: widget.height,
          cacheWidth: widget.maxWidth,
          gaplessPlayback: true,
          frameBuilder: (context, child, frame, sync) {
            if (sync || frame != null) return child;
            return widget.fallback;
          },
          errorBuilder: (_, _, _) {
            _onNetworkError();
            return widget.fallback;
          },
        );
      } else if (_isExtracting) {
        content = Stack(
          fit: StackFit.expand,
          children: [
            widget.fallback,
            const Center(
              child: CustomAnimatedLoader(
                size: 38,
                color: Colors.white,
                icon: Icons.movie_creation_rounded,
              ),
            ),
          ],
        );
      } else {
        content = widget.fallback;
      }
    }

    if (widget.width != null || widget.height != null) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: content,
      );
    }
    return content;
  }
}
