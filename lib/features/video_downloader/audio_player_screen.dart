import 'dart:io';
import 'dart:math';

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
final _kBracketRegex = RegExp(r'\s*\[.*?\]');
final _kParenRegex = RegExp(r'\s*\(.*?\)$');

class AudioPlayerScreen extends StatefulWidget {
  final VideoModel audio;
  final List<VideoModel> playlist;

  const AudioPlayerScreen({
    super.key,
    required this.audio,
    this.playlist = const [],
  });

  @override
  State<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends State<AudioPlayerScreen>
    with TickerProviderStateMixin {
  VideoPlayerController? _playerController;
  late AnimationController _rotationController;
  late AnimationController _equalizerController;

  late List<VideoModel> _audioPlaylist;
  int _currentIndex = 0;
  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _isLooping = false;
  bool _isShuffle = false;
  double _playbackSpeed = 1.0;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );

    _equalizerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _audioPlaylist =
        widget.playlist.isNotEmpty ? widget.playlist : [widget.audio];

    _currentIndex = _audioPlaylist.indexWhere(
      (item) => item.savePath == widget.audio.savePath,
    );
    if (_currentIndex == -1) _currentIndex = 0;

    _initAudioPlayer();
  }

  Future<void> _initAudioPlayer() async {
    final currentItem = _audioPlaylist[_currentIndex];
    final file = File(currentItem.savePath);
    if (!await file.exists()) {
      if (mounted) {
        Get.snackbar('Error', 'Audio file not found');
      }
      return;
    }

    final controller = VideoPlayerController.file(file);
    _playerController = controller;
    await controller.initialize();
    if (!mounted) {
      await controller.dispose();
      return;
    }

    await controller.setPlaybackSpeed(_playbackSpeed);
    controller.addListener(_onPlayerStateChanged);
    await controller.play();

    setState(() {
      _isInitialized = true;
      _isPlaying = true;
      _duration = controller.value.duration;
    });

    _rotationController.repeat();
    _equalizerController.repeat(reverse: true);
  }

  void _onPlayerStateChanged() {
    final controller = _playerController;
    if (!mounted || controller == null) return;
    final value = controller.value;
    setState(() {
      _position = value.position;
      _duration = value.duration;
      _isPlaying = value.isPlaying;
    });

    if (value.isPlaying) {
      if (!_rotationController.isAnimating) _rotationController.repeat();
      if (!_equalizerController.isAnimating) {
        _equalizerController.repeat(reverse: true);
      }
    } else {
      _rotationController.stop();
      _equalizerController.stop();
    }

    if (value.position >= value.duration && value.duration > Duration.zero) {
      if (_isLooping) {
        controller.seekTo(Duration.zero);
        controller.play();
      } else {
        _playNext();
      }
    }
  }

  Future<void> _playAudioAtIndex(int index) async {
    if (index < 0 || index >= _audioPlaylist.length) return;
    final old = _playerController;
    _playerController = null;
    if (old != null) {
      await old.pause();
      old.removeListener(_onPlayerStateChanged);
      await old.dispose();
    }

    if (!mounted) return;
    setState(() {
      _currentIndex = index;
      _isInitialized = false;
      _position = Duration.zero;
      _duration = Duration.zero;
    });

    await _initAudioPlayer();
  }

  void _togglePlayPause() {
    final controller = _playerController;
    if (controller == null || !_isInitialized) return;
    if (_isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
  }

  void _seekRelative(int seconds) {
    final controller = _playerController;
    if (controller == null || !_isInitialized) return;
    final target = _position + Duration(seconds: seconds);
    final clampedMs =
        target.inMilliseconds.clamp(0, _duration.inMilliseconds);
    controller.seekTo(Duration(milliseconds: clampedMs));
  }

  void _cycleSpeed() {
    const speeds = [1.0, 1.25, 1.5, 2.0, 0.75];
    final nextIdx = (speeds.indexOf(_playbackSpeed) + 1) % speeds.length;
    final nextSpeed = speeds[nextIdx];
    setState(() => _playbackSpeed = nextSpeed);
    _playerController?.setPlaybackSpeed(nextSpeed);
  }

  void _playNext() {
    if (_audioPlaylist.isEmpty) return;
    if (_isShuffle && _audioPlaylist.length > 1) {
      var nextRand = Random().nextInt(_audioPlaylist.length);
      if (nextRand == _currentIndex) {
        nextRand = (nextRand + 1) % _audioPlaylist.length;
      }
      _playAudioAtIndex(nextRand);
    } else {
      final nextIndex = (_currentIndex + 1) % _audioPlaylist.length;
      _playAudioAtIndex(nextIndex);
    }
  }

  void _playPrevious() {
    if (_audioPlaylist.isEmpty) return;
    final prevIndex =
        (_currentIndex - 1 + _audioPlaylist.length) % _audioPlaylist.length;
    _playAudioAtIndex(prevIndex);
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$minutes:$seconds';
    return '$minutes:$seconds';
  }

  String _cleanTitle(String rawTitle) {
    return rawTitle
        .replaceAll(_kBracketRegex, '')
        .replaceAll(_kParenRegex, '')
        .trim();
  }

  String _extLabel(VideoModel item) {
    final path = item.savePath.toLowerCase();
    if (path.endsWith('.mp3')) return 'MP3';
    if (path.endsWith('.opus')) return 'OPUS';
    if (path.endsWith('.wav')) return 'WAV';
    return 'M4A';
  }

  String _sizeLabel(VideoModel item) {
    if (Get.isRegistered<VideoDownloaderController>()) {
      return Get.find<VideoDownloaderController>().getFileSize(item.savePath);
    }
    return '';
  }

  Future<void> _shareCurrent(VideoModel current) async {
    final file = File(current.savePath);
    if (await file.exists()) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(current.savePath)], text: current.title),
      );
    } else {
      await SharePlus.instance.share(
        ShareParams(text: '${current.title}\n${current.url}'),
      );
    }
  }

  void _showPlaylistBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF131822),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                          Icons.queue_music_rounded,
                          color: _kGlowBlue,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Music Queue (${_audioPlaylist.length})',
                        style: openSansBold.copyWith(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(color: Colors.white12),
              Expanded(
                child: ListView.separated(
                  itemCount: _audioPlaylist.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    final item = _audioPlaylist[i];
                    final isPlayingThis = i == _currentIndex;
                    return Material(
                      color: isPlayingThis
                          ? _kBlue.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isPlayingThis
                                ? _kGlowBlue.withValues(alpha: 0.5)
                                : Colors.white10,
                          ),
                        ),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: isPlayingThis
                                ? AppUi.accentGradient(_kBlue)
                                : null,
                            color: isPlayingThis ? null : Colors.white10,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            isPlayingThis
                                ? Icons.graphic_eq_rounded
                                : Icons.music_note_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          _cleanTitle(item.title),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: openSansSemiBold.copyWith(
                            color: isPlayingThis ? _kGlowBlue : Colors.white,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Text(
                          '${_extLabel(item)} • ${item.platform.isNotEmpty ? item.platform : "Audio Track"}',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 11.5,
                          ),
                        ),
                        trailing: isPlayingThis
                            ? const Icon(
                                Icons.volume_up_rounded,
                                color: _kGlowBlue,
                                size: 18,
                              )
                            : const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white38,
                                size: 20,
                              ),
                        onTap: () {
                          Navigator.pop(ctx);
                          _playAudioAtIndex(i);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _playerController?.removeListener(_onPlayerStateChanged);
    _playerController?.dispose();
    _rotationController.dispose();
    _equalizerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _audioPlaylist[_currentIndex];
    final displayTitle = _cleanTitle(current.title);
    final sizeText = _sizeLabel(current);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0D14),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.35),
            radius: 1.15,
            colors: [
              Color(0xFF132645),
              Color(0xFF0D1320),
              Color(0xFF080A0F),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            child: Column(
              children: [
                // ── Top Glass Header Bar ─────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _GlassCircleButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Get.back(),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isPlaying
                                  ? const Color(0xFF00E676)
                                  : _kGlowBlue,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            _isPlaying ? 'NOW PLAYING' : 'AUDIO PLAYER',
                            style: openSansBold.copyWith(
                              color: Colors.white,
                              fontSize: 11,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _GlassCircleButton(
                      icon: Icons.queue_music_rounded,
                      onTap: _showPlaylistBottomSheet,
                    ),
                  ],
                ),

                const Spacer(),

                // ── Glowing Vinyl Artwork Disc ───────────────────────────────
                AnimatedScale(
                  scale: _isPlaying ? 1.0 : 0.94,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 450),
                        width: 266,
                        height: 266,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              _kGlowBlue.withValues(
                                alpha: _isPlaying ? 0.38 : 0.14,
                              ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      RotationTransition(
                        turns: _rotationController,
                        child: Container(
                          width: 232,
                          height: 232,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                              width: 1.5,
                            ),
                            gradient: const SweepGradient(
                              colors: [
                                Color(0xFF1F242E),
                                Color(0xFF0E1117),
                                Color(0xFF2B3342),
                                Color(0xFF0E1117),
                                Color(0xFF1F242E),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.55),
                                blurRadius: 28,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              for (final d in [204.0, 174.0, 144.0])
                                Container(
                                  width: d,
                                  height: d,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.06),
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              Container(
                                width: 108,
                                height: 108,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: AppUi.accentGradient(_kBlue),
                                  boxShadow: AppUi.softGlow(
                                    _kGlowBlue,
                                    opacity: 0.45,
                                  ),
                                ),
                                child: ClipOval(
                                  child: current.thumbnailUrl.isNotEmpty
                                      ? Image.network(
                                          current.thumbnailUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              _defaultVinylCenter(),
                                        )
                                      : _defaultVinylCenter(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!_isInitialized)
                        const CustomAnimatedLoader(
                          size: 64,
                          color: _kGlowBlue,
                          icon: Icons.music_note_rounded,
                        ),
                    ],
                  ),
                ),

                const Spacer(),

                // ── Track Info & Live Multi-bar Visualizer ───────────────────
                Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: Text(
                        displayTitle,
                        key: ValueKey(displayTitle),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: openSansExtraBold.copyWith(
                          color: Colors.white,
                          fontSize: 19,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _TrackBadge(
                          label: _extLabel(current),
                          color: _kGlowBlue,
                        ),
                        const SizedBox(width: 8),
                        _TrackBadge(
                          label: current.platform.isNotEmpty
                              ? current.platform
                              : 'Toolmate Audio',
                          color: Colors.white70,
                          subtle: true,
                        ),
                        if (sizeText.isNotEmpty && sizeText != '-- MB') ...[
                          const SizedBox(width: 8),
                          _TrackBadge(
                            label: sizeText,
                            color: Colors.white70,
                            subtle: true,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 22,
                      child: _isPlaying
                          ? _buildEqualizerBars()
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                9,
                                (_) => Container(
                                  width: 3,
                                  height: 4,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ).animate().fadeIn(duration: 280.ms),

                const SizedBox(height: 18),

                // ── Glass Control Deck ───────────────────────────────────────
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    children: [
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          activeTrackColor: _kGlowBlue,
                          inactiveTrackColor: Colors.white12,
                          thumbColor: Colors.white,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6.5,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 14,
                          ),
                        ),
                        child: Slider(
                          value: _duration.inMilliseconds > 0
                              ? _position.inMilliseconds
                                  .toDouble()
                                  .clamp(0.0, _duration.inMilliseconds.toDouble())
                              : 0.0,
                          max: _duration.inMilliseconds > 0
                              ? _duration.inMilliseconds.toDouble()
                              : 1.0,
                          onChanged: (val) {
                            _playerController?.seekTo(
                              Duration(milliseconds: val.toInt()),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatDuration(_position),
                              style: openSansSemiBold.copyWith(
                                color: Colors.white70,
                                fontSize: 11.5,
                              ),
                            ),
                            Text(
                              _formatDuration(_duration),
                              style: openSansSemiBold.copyWith(
                                color: Colors.white54,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            tooltip: 'Shuffle',
                            icon: Icon(
                              Icons.shuffle_rounded,
                              color: _isShuffle ? _kGlowBlue : Colors.white38,
                              size: 21,
                            ),
                            onPressed: () {
                              setState(() => _isShuffle = !_isShuffle);
                            },
                          ),
                          IconButton(
                            tooltip: 'Previous',
                            icon: const Icon(
                              Icons.skip_previous_rounded,
                              color: Colors.white,
                              size: 34,
                            ),
                            onPressed: _playPrevious,
                          ),
                          GestureDetector(
                            onTap: _togglePlayPause,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [_kGlowBlue, _kBlue],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _kGlowBlue.withValues(
                                      alpha: _isPlaying ? 0.55 : 0.3,
                                    ),
                                    blurRadius: _isPlaying ? 22 : 12,
                                    spreadRadius: _isPlaying ? 2 : 0,
                                  ),
                                ],
                              ),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                child: Icon(
                                  _isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  key: ValueKey(_isPlaying),
                                  color: Colors.white,
                                  size: 36,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next',
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              color: Colors.white,
                              size: 34,
                            ),
                            onPressed: _playNext,
                          ),
                          IconButton(
                            tooltip: 'Repeat',
                            icon: Icon(
                              Icons.repeat_rounded,
                              color: _isLooping ? _kGlowBlue : Colors.white38,
                              size: 21,
                            ),
                            onPressed: () {
                              setState(() => _isLooping = !_isLooping);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _MiniControlChip(
                            icon: Icons.replay_10_rounded,
                            label: '-10s',
                            onTap: () => _seekRelative(-10),
                          ),
                          _MiniControlChip(
                            icon: Icons.speed_rounded,
                            label: '${_playbackSpeed}x',
                            onTap: _cycleSpeed,
                          ),
                          _MiniControlChip(
                            icon: Icons.share_rounded,
                            label: 'Share',
                            onTap: () => _shareCurrent(current),
                          ),
                          _MiniControlChip(
                            icon: Icons.forward_10_rounded,
                            label: '+10s',
                            onTap: () => _seekRelative(10),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEqualizerBars() {
    return AnimatedBuilder(
      animation: _equalizerController,
      builder: (context, _) {
        final v = _equalizerController.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(9, (i) {
            final phase = v * pi + (i * 0.65);
            final h = (6.0 + 14.0 * sin(phase).abs()).clamp(4.0, 20.0);
            return Container(
              width: 3.5,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.lightBlueAccent, _kBlue],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _defaultVinylCenter() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kGlowBlue, _kBlue],
        ),
      ),
      child: const Center(
        child: Icon(Icons.music_note_rounded, color: Colors.white, size: 42),
      ),
    );
  }
}

class _GlassCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _GlassCircleButton({required this.icon, required this.onTap});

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
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

class _TrackBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool subtle;

  const _TrackBadge({
    required this.label,
    required this.color,
    this.subtle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: subtle
            ? Colors.white.withValues(alpha: 0.07)
            : color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: subtle ? Colors.white12 : color.withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        label,
        style: openSansSemiBold.copyWith(color: color, fontSize: 11),
      ),
    );
  }
}

class _MiniControlChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MiniControlChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 15),
            const SizedBox(width: 4),
            Text(
              label,
              style: openSansSemiBold.copyWith(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
