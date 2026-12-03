import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import '../../core/style.dart';
import 'video_model.dart';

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
  late VideoPlayerController _playerController;
  late AnimationController _rotationController;
  late AnimationController _equalizerController;

  late List<VideoModel> _audioPlaylist;
  int _currentIndex = 0;
  bool _isPlaying = false;
  bool _isLooping = false;
  bool _isShuffle = false;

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
      duration: const Duration(milliseconds: 600),
    );

    _audioPlaylist = widget.playlist.isNotEmpty
        ? widget.playlist
        : [widget.audio];

    _currentIndex = _audioPlaylist.indexWhere(
      (item) => item.savePath == widget.audio.savePath,
    );
    if (_currentIndex == -1) _currentIndex = 0;

    _initAudioPlayer();
  }

  Future<void> _initAudioPlayer() async {
    final currentItem = _audioPlaylist[_currentIndex];
    final file = File(currentItem.savePath);
    if (!file.existsSync()) {
      Get.snackbar('Error', 'Audio file not found');
      return;
    }

    _playerController = VideoPlayerController.file(file);
    await _playerController.initialize();

    _playerController.addListener(_onPlayerStateChanged);
    await _playerController.play();

    setState(() {
      _isPlaying = true;
      _duration = _playerController.value.duration;
    });

    _rotationController.repeat();
    _equalizerController.repeat(reverse: true);
  }

  void _onPlayerStateChanged() {
    if (!mounted) return;
    final value = _playerController.value;
    setState(() {
      _position = value.position;
      _duration = value.duration;
      _isPlaying = value.isPlaying;
    });

    if (value.isPlaying) {
      if (!_rotationController.isAnimating) _rotationController.repeat();
      if (!_equalizerController.isAnimating) _equalizerController.repeat(reverse: true);
    } else {
      _rotationController.stop();
      _equalizerController.stop();
    }

    if (value.position >= value.duration && value.duration > Duration.zero) {
      if (_isLooping) {
        _playerController.seekTo(Duration.zero);
        _playerController.play();
      } else {
        _playNext();
      }
    }
  }

  Future<void> _playAudioAtIndex(int index) async {
    if (index < 0 || index >= _audioPlaylist.length) return;
    await _playerController.pause();
    _playerController.removeListener(_onPlayerStateChanged);
    _playerController.dispose();

    setState(() {
      _currentIndex = index;
      _position = Duration.zero;
    });

    await _initAudioPlayer();
  }

  void _togglePlayPause() {
    if (_isPlaying) {
      _playerController.pause();
    } else {
      _playerController.play();
    }
  }

  void _playNext() {
    if (_audioPlaylist.isEmpty) return;
    if (_isShuffle) {
      final nextRand = Random().nextInt(_audioPlaylist.length);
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
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String _cleanTitle(String rawTitle) {
    return rawTitle
        .replaceAll(RegExp(r'\s*\[.*?\]'), '')
        .replaceAll(RegExp(r'\s*\(.*?\)$'), '')
        .trim();
  }

  void _showPlaylistBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF18181C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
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
                  Text(
                    'Music Queue (${_audioPlaylist.length})',
                    style: openSansBold.copyWith(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(color: Colors.white12),
              Expanded(
                child: ListView.builder(
                  itemCount: _audioPlaylist.length,
                  itemBuilder: (_, i) {
                    final item = _audioPlaylist[i];
                    final isPlayingThis = i == _currentIndex;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      tileColor: isPlayingThis
                          ? const Color(0xFF1565C0).withValues(alpha: 0.18)
                          : Colors.transparent,
                      leading: Icon(
                        isPlayingThis
                            ? Icons.graphic_eq_rounded
                            : Icons.music_note_rounded,
                        color: isPlayingThis ? const Color(0xFF2196F3) : Colors.white54,
                      ),
                      title: Text(
                        _cleanTitle(item.title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: openSansSemiBold.copyWith(
                          color: isPlayingThis ? const Color(0xFF2196F3) : Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        item.platform.isNotEmpty ? item.platform : 'Audio Track',
                        style: const TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _playAudioAtIndex(i);
                      },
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
    _playerController.removeListener(_onPlayerStateChanged);
    _playerController.dispose();
    _rotationController.dispose();
    _equalizerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _audioPlaylist[_currentIndex];
    final displayTitle = _cleanTitle(current.title);

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F13),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF1565C0),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.audiotrack_rounded, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
            Text(
              'Toolmate Audio Player',
              style: openSansBold.copyWith(color: Colors.white, fontSize: 15),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.queue_music_rounded, color: Colors.white),
            onPressed: _showPlaylistBottomSheet,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // ── Glowing Album Vinyl Disc ─────────────────────────────────────────
              Stack(
                alignment: Alignment.center,
                children: [
                  // Ambient Glowing Halo
                  Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1565C0).withValues(alpha: _isPlaying ? 0.45 : 0.15),
                          blurRadius: 40,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                  ),

                  RotationTransition(
                    turns: _rotationController,
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0xFF2C2C34),
                            Color(0xFF121216),
                            Color(0xFF000000),
                          ],
                          stops: [0.3, 0.7, 1.0],
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Vinyl grooves
                          Container(
                            width: 210,
                            height: 210,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 6),
                            ),
                          ),
                          Container(
                            width: 160,
                            height: 160,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 5),
                            ),
                          ),
                          // Center Artwork
                          ClipOval(
                            child: SizedBox(
                              width: 96,
                              height: 96,
                              child: current.thumbnailUrl.isNotEmpty
                                  ? Image.network(
                                      current.thumbnailUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (ctx, err, st) => _defaultVinylCenter(),
                                    )
                                  : _defaultVinylCenter(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // ── Title & Smart Equalizer Bars ──────────────────────────────────
              Column(
                children: [
                  Text(
                    displayTitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: openSansBold.copyWith(
                      color: Colors.white,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        current.platform.isNotEmpty ? current.platform : 'Toolmate Audio',
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                      const SizedBox(width: 8),
                      if (_isPlaying) _buildEqualizerBars(),
                    ],
                  ),
                ],
              ),

              // ── Progress Slider ───────────────────────────────────────────────
              Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: const Color(0xFF2196F3),
                      inactiveTrackColor: Colors.white12,
                      thumbColor: Colors.white,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                    ),
                    child: Slider(
                      value: _position.inMilliseconds
                          .toDouble()
                          .clamp(0.0, _duration.inMilliseconds.toDouble()),
                      max: _duration.inMilliseconds > 0
                          ? _duration.inMilliseconds.toDouble()
                          : 1.0,
                      onChanged: (val) {
                        _playerController
                            .seekTo(Duration(milliseconds: val.toInt()));
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(_position),
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        Text(
                          _formatDuration(_duration),
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // ── Smart Playback Controls ───────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.shuffle_rounded,
                      color: _isShuffle ? const Color(0xFF2196F3) : Colors.white38,
                      size: 22,
                    ),
                    onPressed: () {
                      setState(() => _isShuffle = !_isShuffle);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_previous_rounded,
                        color: Colors.white, size: 38),
                    onPressed: _playPrevious,
                  ),
                  GestureDetector(
                    onTap: _togglePlayPause,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2196F3), Color(0xFF1565C0)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1565C0).withValues(alpha: 0.5),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next_rounded,
                        color: Colors.white, size: 38),
                    onPressed: _playNext,
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.repeat_rounded,
                      color: _isLooping ? const Color(0xFF2196F3) : Colors.white38,
                      size: 22,
                    ),
                    onPressed: () {
                      setState(() => _isLooping = !_isLooping);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEqualizerBars() {
    return AnimatedBuilder(
      animation: _equalizerController,
      builder: (context, child) {
        final v = _equalizerController.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _eqBar((12 * (0.4 + 0.6 * sin(v * pi))).clamp(4.0, 16.0)),
            const SizedBox(width: 2),
            _eqBar((16 * (0.3 + 0.7 * cos(v * pi))).clamp(4.0, 16.0)),
            const SizedBox(width: 2),
            _eqBar((10 * (0.5 + 0.5 * sin((v + 0.5) * pi))).clamp(4.0, 16.0)),
          ],
        );
      },
    );
  }

  Widget _eqBar(double height) {
    return Container(
      width: 3,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF2196F3),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _defaultVinylCenter() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2196F3), Color(0xFF1565C0)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.music_note_rounded, color: Colors.white, size: 40),
      ),
    );
  }
}
