import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../services/api_client.dart';

/// Clean video player without any native control bar.
/// Lazily initializes MediaCodec only when played (or autoPlay == true),
/// and ensures only one video plays at a time to prevent MediaCodec pipeline overload.
class CleanVideoPlayer extends StatefulWidget {
  final String url;
  final double? aspectRatio;
  final bool autoPlay;
  final double maxHeight;
  final VoidCallback? onOpenFullScreen;

  const CleanVideoPlayer({
    super.key,
    required this.url,
    this.aspectRatio,
    this.autoPlay = false,
    this.maxHeight = 380,
    this.onOpenFullScreen,
  });

  @override
  State<CleanVideoPlayer> createState() => _CleanVideoPlayerState();
}

class _CleanVideoPlayerState extends State<CleanVideoPlayer> {
  static VideoPlayerController? _activeController;
  VideoPlayerController? _controller;
  bool _initializing = false;
  bool _initialized = false;
  bool _muted = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoPlay) {
      _initAndPlay();
    }
  }

  @override
  void didUpdateWidget(covariant CleanVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoPlay && !oldWidget.autoPlay) {
      _initAndPlay();
    } else if (!widget.autoPlay && oldWidget.autoPlay) {
      _stopAndDispose();
    }
  }

  void _stopAndDispose() {
    final old = _controller;
    if (_activeController == old) {
      _activeController = null;
    }
    _controller = null;
    _initialized = false;
    _initializing = false;
    old?.dispose();
    if (mounted) setState(() {});
  }

  Future<void> _initAndPlay() async {
    if (_initializing || _initialized) return;
    setState(() {
      _initializing = true;
      _hasError = false;
    });

    final resolved = ApiClient.instance.resolveMediaUrl(widget.url);
    final ctrl = VideoPlayerController.networkUrl(Uri.parse(resolved));
    try {
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.setVolume(_muted ? 0.0 : 1.0);
      if (_activeController != null && _activeController != ctrl) {
        await _activeController!.pause();
      }
      _activeController = ctrl;
      await ctrl.play();
      if (!mounted || !widget.autoPlay) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _initialized = true;
        _initializing = false;
      });
    } catch (_) {
      await ctrl.dispose();
      if (mounted) {
        setState(() {
          _hasError = true;
          _initializing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    if (_activeController == _controller) {
      _activeController = null;
    }
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlay() {
    if (!_initialized || _controller == null) {
      _initAndPlay();
      return;
    }
    setState(() {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
        if (_activeController == _controller) {
          _activeController = null;
        }
      } else {
        if (_activeController != null && _activeController != _controller) {
          _activeController!.pause();
        }
        _activeController = _controller;
        _controller!.play();
      }
    });
  }

  void _toggleMute() {
    if (!_initialized || _controller == null) return;
    setState(() {
      _muted = !_muted;
      _controller!.setVolume(_muted ? 0.0 : 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return Container(
        height: 240,
        color: Colors.black87,
        alignment: Alignment.center,
        child: const Icon(Icons.videocam_off, color: Colors.white54, size: 36),
      );
    }

    if (_initializing) {
      return Container(
        height: 240,
        color: Colors.black,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: Colors.white70, strokeWidth: 2),
      );
    }

    if (!_initialized || _controller == null) {
      return GestureDetector(
        onTap: widget.onOpenFullScreen ?? _initAndPlay,
        child: Container(
          height: 260,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 42),
          ),
        ),
      );
    }

    final ratio = widget.aspectRatio ??
        (_controller!.value.aspectRatio > 0 ? _controller!.value.aspectRatio : 9 / 16);

    return GestureDetector(
      onTap: widget.onOpenFullScreen ?? _togglePlay,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            color: Colors.black,
            width: double.infinity,
            constraints: BoxConstraints(maxHeight: widget.maxHeight),
            child: Center(
              child: AspectRatio(
                aspectRatio: ratio,
                child: VideoPlayer(_controller!),
              ),
            ),
          ),
          if (!_controller!.value.isPlaying)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 38),
            ),
          Positioned(
            right: 10,
            bottom: 10,
            child: GestureDetector(
              onTap: _toggleMute,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
