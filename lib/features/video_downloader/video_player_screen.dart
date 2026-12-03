import 'dart:io';
import 'package:flutter/material.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'video_model.dart';
import 'package:get/get.dart';

class VideoPlayerScreen extends StatefulWidget {
  final VideoModel video;
  const VideoPlayerScreen({super.key, required this.video});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late VideoPlayerController _videoPlayerController;
  ChewieController? _chewieController;
  double _currentSpeed = 1.0;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    _videoPlayerController =
        VideoPlayerController.file(File(widget.video.savePath));
    await _videoPlayerController.initialize();

    _chewieController = ChewieController(
      videoPlayerController: _videoPlayerController,
      autoPlay: true,
      looping: false,
      aspectRatio: _videoPlayerController.value.aspectRatio,
      materialProgressColors: ChewieProgressColors(
        playedColor: const Color(0xFF1565C0),
        handleColor: const Color(0xFF1565C0),
        backgroundColor: Colors.grey,
        bufferedColor: Colors.white.withValues(alpha: 0.5),
      ),
      placeholder: Container(color: Colors.black),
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
    setState(() {});
  }

  void _seekRelative(int seconds) {
    final currentPos = _videoPlayerController.value.position;
    final targetPos = currentPos + Duration(seconds: seconds);
    _videoPlayerController.seekTo(targetPos);
  }

  void _showSpeedDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text('Playback Speed',
              style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: speeds.map((sp) {
              final isSel = _currentSpeed == sp;
              return ListTile(
                title: Text('${sp}x',
                    style: TextStyle(
                        color: isSel ? const Color(0xFF1565C0) : Colors.white,
                        fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
                trailing: isSel
                    ? const Icon(Icons.check_circle_rounded,
                        color: Color(0xFF1565C0))
                    : null,
                onTap: () {
                  setState(() {
                    _currentSpeed = sp;
                    _videoPlayerController.setPlaybackSpeed(sp);
                  });
                  Navigator.pop(ctx);
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: Text(
          widget.video.title,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.speed_rounded, color: Colors.white),
            tooltip: 'Playback Speed',
            onPressed: _showSpeedDialog,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: _chewieController != null &&
                  _chewieController!.videoPlayerController.value.isInitialized
              ? Chewie(
                  controller: _chewieController!,
                )
              : const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF1565C0)),
                    SizedBox(height: 20),
                    Text(
                      'Loading Video...',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
