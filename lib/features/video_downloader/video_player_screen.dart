import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import '../../core/app_ui.dart';
import '../../core/style.dart';
import 'video_downloader_controller.dart';
import 'video_model.dart';
import 'widgets/downloader_motion_widgets.dart';

const _kBlue = AppUi.brandDeep;
const _kGlowBlue = Color(0xFF2196F3);

class VideoPlayerScreen extends StatefulWidget {
  final VideoModel video;
  const VideoPlayerScreen({super.key, required this.video});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  double _currentSpeed = 1.0;
  bool _isLooping = false;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    final file = File(widget.video.savePath);
    if (!await file.exists()) {
      if (mounted) {
        setState(() => _loadError = 'Video file not found on device.');
      }
      return;
    }

    final controller = VideoPlayerController.file(file);
    _videoPlayerController = controller;
    try {
      await controller.initialize();
    } catch (e) {
      if (mounted) {
        setState(() => _loadError = 'Failed to initialize video player.');
      }
      return;
    }

    if (!mounted) {
      await controller.dispose();
      return;
    }

    controller.addListener(_syncState);

    _chewieController = ChewieController(
      videoPlayerController: controller,
      autoPlay: true,
      looping: _isLooping,
      aspectRatio: controller.value.aspectRatio > 0
          ? controller.value.aspectRatio
          : 16 / 9,
      materialProgressColors: ChewieProgressColors(
        playedColor: _kGlowBlue,
        handleColor: Colors.white,
        backgroundColor: Colors.white24,
        bufferedColor: Colors.white.withValues(alpha: 0.45),
      ),
      placeholder: Container(color: const Color(0xFF0A0D14)),
      autoInitialize: true,
      allowedScreenSleep: false,
      showOptions: true,
      additionalOptions: (context) {
        return <OptionItem>[
          OptionItem(
            onTap: (ctx) {
              Navigator.pop(ctx);
              _showSpeedDialog();
            },
            iconData: Icons.speed_rounded,
            title: 'Playback Speed (${_currentSpeed}x)',
          ),
          OptionItem(
            onTap: (ctx) {
              Navigator.pop(ctx);
              _seekRelative(-10);
            },
            iconData: Icons.replay_10_rounded,
            title: 'Rewind 10 Seconds',
          ),
          OptionItem(
            onTap: (ctx) {
              Navigator.pop(ctx);
              _seekRelative(10);
            },
            iconData: Icons.forward_10_rounded,
            title: 'Forward 10 Seconds',
          ),
        ];
      },
      errorBuilder: (context, errorMessage) {
        return Center(
          child: Text(
            errorMessage,
            style: const TextStyle(color: Colors.white),
          ),
        );
      },
    );

    setState(() {
      _isPlaying = controller.value.isPlaying;
      _duration = controller.value.duration;
    });
  }

  void _syncState() {
    final controller = _videoPlayerController;
    if (!mounted || controller == null) return;
    final val = controller.value;
    if (val.position != _position ||
        val.duration != _duration ||
        val.isPlaying != _isPlaying) {
      setState(() {
        _position = val.position;
        _duration = val.duration;
        _isPlaying = val.isPlaying;
      });
    }
  }

  void _seekRelative(int seconds) {
    final controller = _videoPlayerController;
    if (controller == null || !controller.value.isInitialized) return;
    final currentPos = controller.value.position;
    final targetPos = currentPos + Duration(seconds: seconds);
    final clampedMs = targetPos.inMilliseconds
        .clamp(0, controller.value.duration.inMilliseconds);
    controller.seekTo(Duration(milliseconds: clampedMs));
  }

  void _togglePlayPause() {
    final controller = _videoPlayerController;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
  }

  void _toggleLoop() {
    final controller = _videoPlayerController;
    if (controller == null) return;
    final next = !_isLooping;
    controller.setLooping(next);
    setState(() => _isLooping = next);
  }

  Future<void> _shareVideo() async {
    final file = File(widget.video.savePath);
    if (await file.exists()) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(widget.video.savePath)], text: widget.video.title),
      );
    } else {
      await SharePlus.instance.share(
        ShareParams(text: '${widget.video.title}\n${widget.video.url}'),
      );
    }
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$minutes:$seconds';
    return '$minutes:$seconds';
  }

  String _sizeLabel() {
    if (Get.isRegistered<VideoDownloaderController>()) {
      return Get.find<VideoDownloaderController>()
          .getFileSize(widget.video.savePath);
    }
    return '';
  }

  void _showSpeedDialog() {
    Get.dialog(
      AnimatedDialogShell(
        backgroundColor: const Color(0xFF141822),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _kBlue.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.speed_rounded,
                    color: _kGlowBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Playback Speed',
                  style: openSansBold.copyWith(
                    color: Colors.white,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((sp) {
                final isSel = _currentSpeed == sp;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _currentSpeed = sp;
                      _videoPlayerController?.setPlaybackSpeed(sp);
                    });
                    Get.back();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSel
                          ? _kBlue
                          : Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSel ? _kGlowBlue : Colors.white12,
                      ),
                    ),
                    child: Text(
                      '${sp}x',
                      style: openSansBold.copyWith(
                        color: isSel ? Colors.white : Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _videoPlayerController?.removeListener(_syncState);
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sizeText = _sizeLabel();
    final progress = _duration.inMilliseconds > 0
        ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFF080A0F),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.2),
            radius: 1.25,
            colors: [
              Color(0xFF101D35),
              Color(0xFF0B0E17),
              Color(0xFF06080C),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Cinematic Top Glass Bar ────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    _VideoGlassButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Get.back(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.video.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: openSansBold.copyWith(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (widget.video.platform.isNotEmpty)
                                widget.video.platform,
                              'MP4 Video',
                              if (sizeText.isNotEmpty && sizeText != '-- MB')
                                sizeText,
                            ].join(' • '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _showSpeedDialog,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Text(
                          '${_currentSpeed}x',
                          style: openSansBold.copyWith(
                            color: _kGlowBlue,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _VideoGlassButton(
                      icon: Icons.share_rounded,
                      onTap: _shareVideo,
                    ),
                  ],
                ),
              ),

              // ── Framed Video Stage ─────────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Center(
                    child: _loadError != null
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: Colors.redAccent,
                                size: 48,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _loadError!,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          )
                        : (_chewieController != null &&
                                (_videoPlayerController?.value.isInitialized ??
                                    false))
                            ? Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _kBlue.withValues(alpha: 0.22),
                                      blurRadius: 28,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: AspectRatio(
                                  aspectRatio: _videoPlayerController!
                                              .value.aspectRatio >
                                          0
                                      ? _videoPlayerController!
                                          .value.aspectRatio
                                      : 16 / 9,
                                  child: Chewie(controller: _chewieController!),
                                ),
                              ).animate().fadeIn(duration: 260.ms)
                            : const CustomAnimatedLoader(
                                size: 70,
                                color: _kGlowBlue,
                                icon: Icons.play_arrow_rounded,
                                label: 'Loading Video...',
                                labelStyle: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                  ),
                ),
              ),

              // ── Bottom Quick-Control Glass Dock ────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MotionProgressBar(
                        progress: progress,
                        color: _kGlowBlue,
                        height: 6,
                        icon: _isPlaying
                            ? Icons.play_circle_filled_rounded
                            : Icons.pause_circle_filled_rounded,
                        leadingText: _formatDuration(_position),
                        trailingText: _formatDuration(_duration),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _VideoControlChip(
                            icon: Icons.repeat_rounded,
                            label: 'Loop',
                            active: _isLooping,
                            onTap: _toggleLoop,
                          ),
                          _VideoControlChip(
                            icon: Icons.replay_10_rounded,
                            label: '-10s',
                            onTap: () => _seekRelative(-10),
                          ),
                          GestureDetector(
                            onTap: _togglePlayPause,
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [_kGlowBlue, _kBlue],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: AppUi.softGlow(
                                  _kGlowBlue,
                                  opacity: 0.45,
                                ),
                              ),
                              child: Icon(
                                _isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ),
                          _VideoControlChip(
                            icon: Icons.forward_10_rounded,
                            label: '+10s',
                            onTap: () => _seekRelative(10),
                          ),
                          _VideoControlChip(
                            icon: Icons.fullscreen_rounded,
                            label: 'Full',
                            onTap: () => _chewieController?.enterFullScreen(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoGlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _VideoGlassButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      shape: const CircleBorder(side: BorderSide(color: Colors.white12)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 19),
        ),
      ),
    );
  }
}

class _VideoControlChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _VideoControlChip({
    required this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? _kBlue.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? _kGlowBlue : Colors.white10,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: active ? _kGlowBlue : Colors.white70,
              size: 18,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: openSansSemiBold.copyWith(
                color: active ? _kGlowBlue : Colors.white70,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
