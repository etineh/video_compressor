import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_compressor/presentation/widgets/app_bar.dart';
import 'package:video_compressor/presentation/widgets/custom_text_wg.dart';
import 'package:video_player/video_player.dart';

/// Plays the compressed video, so people can judge it before saving.
class VideoPlayerScreen extends StatefulWidget {
  final File file;
  final String title;

  const VideoPlayerScreen({super.key, required this.file, required this.title});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final VideoPlayerController _video = VideoPlayerController.file(
    widget.file,
  );
  ChewieController? _player;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _video.initialize();
      if (!mounted) return;
      setState(() {
        _player = ChewieController(
          videoPlayerController: _video,
          autoPlay: true,
          aspectRatio: _video.value.aspectRatio,
          showOptions: false,
          // Already a full page, and turning the phone works.
          allowFullScreen: false,
        );
      });
    } catch (e) {
      debugPrint('VideoPlayerScreen._load failed: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: CustomAppBar(title: widget.title, onBlack: true),
      body: SafeArea(
        child: Center(
          child: _failed
              ? const CustomText(
                  text: "Couldn't play that video",
                  color: Colors.white,
                )
              : player == null
              ? const CircularProgressIndicator(color: Colors.white)
              : Chewie(controller: player),
        ),
      ),
    );
  }
}
