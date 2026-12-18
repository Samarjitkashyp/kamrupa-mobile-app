import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/avatar.dart';
import '../widgets/post_card.dart';

class ReelsViewerScreen extends StatefulWidget {
  final List<PostModel> reels;
  final int initialIndex;
  final UserModel currentUser;
  final ValueChanged<int> onOpenProfile;
  final VoidCallback onRefresh;

  const ReelsViewerScreen({
    super.key,
    required this.reels,
    required this.initialIndex,
    required this.currentUser,
    required this.onOpenProfile,
    required this.onRefresh,
  });

  @override
  State<ReelsViewerScreen> createState() => _ReelsViewerScreenState();
}

class _ReelsViewerScreenState extends State<ReelsViewerScreen> {
  late PageController _pageCtrl;
  late int _currentIndex;
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.reels.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.reels.length - 1);
    _pageCtrl = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reels.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: const Text('Reels'),
        ),
        body: const Center(
          child: Text('No videos available', style: TextStyle(color: Colors.white70)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageCtrl,
            scrollDirection: Axis.vertical,
            itemCount: widget.reels.length,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            itemBuilder: (_, i) => _ReelPageItem(
              key: ValueKey(widget.reels[i].id),
              post: widget.reels[i],
              isActive: i == _currentIndex,
              muted: _muted,
              currentUser: widget.currentUser,
              onToggleMute: () => setState(() => _muted = !_muted),
              onOpenProfile: (uid) {
                Navigator.pop(context);
                widget.onOpenProfile(uid);
              },
              onRefresh: widget.onRefresh,
            ),
          ),
          // Top floating bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 26,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Reels',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => setState(() => _muted = !_muted),
                    icon: Icon(
                      _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                      color: Colors.white,
                      shadows: const [Shadow(color: Colors.black54, blurRadius: 8)],
                    ),
                    tooltip: _muted ? 'Unmute' : 'Mute',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReelPageItem extends StatefulWidget {
  final PostModel post;
  final bool isActive;
  final bool muted;
  final UserModel currentUser;
  final VoidCallback onToggleMute;
  final ValueChanged<int> onOpenProfile;
  final VoidCallback onRefresh;

  const _ReelPageItem({
    super.key,
    required this.post,
    required this.isActive,
    required this.muted,
    required this.currentUser,
    required this.onToggleMute,
    required this.onOpenProfile,
    required this.onRefresh,
  });

  @override
  State<_ReelPageItem> createState() => _ReelPageItemState();
}

class _ReelPageItemState extends State<_ReelPageItem> with TickerProviderStateMixin {
  static const List<Shadow> _iconShadows = [
    Shadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 1)),
  ];

  VideoPlayerController? _ctrl;
  bool _ready = false;
  bool _hasError = false;

  String? _myReaction;
  late int _reactionsCount;
  late int _commentsCount;
  late int _sharesCount;
  late bool _isSaved;
  bool _captionExpanded = false;

  // Tap play/pause feedback
  bool _showPlayPauseFlash = false;
  IconData _flashIcon = Icons.pause_rounded;
  Timer? _flashTimer;

  // Double-tap heart burst
  late final AnimationController _heartBurstCtrl;
  late final Animation<double> _heartScale;
  late final Animation<double> _heartOpacity;
  Offset? _heartTapPos;
  bool _showHeartBurst = false;

  // Like button bounce
  late final AnimationController _likeBounceCtrl;
  late final Animation<double> _likeBounceScale;

  // Spinning audio disc
  late final AnimationController _discCtrl;

  @override
  void initState() {
    super.initState();
    _myReaction = widget.post.myReaction;
    _reactionsCount = widget.post.reactionsCount;
    _commentsCount = widget.post.commentsCount;
    _sharesCount = widget.post.sharesCount;
    _isSaved = widget.post.isSaved;

    _heartBurstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.3, end: 1.25).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.25, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.15).chain(CurveTween(curve: Curves.easeIn)),
        weight: 30,
      ),
    ]).animate(_heartBurstCtrl);
    _heartOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 15),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 35),
    ]).animate(_heartBurstCtrl);
    _heartBurstCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _showHeartBurst = false);
      }
    });

    _likeBounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _likeBounceScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.35).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.35, end: 1.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 50,
      ),
    ]).animate(_likeBounceCtrl);

    _discCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );

    if (widget.isActive) {
      _initVideo();
    }
  }

  @override
  void didUpdateWidget(covariant _ReelPageItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      if (_ctrl == null) {
        _initVideo();
      } else {
        _ctrl!.setVolume(widget.muted ? 0.0 : 1.0);
        _ctrl!.play();
        _syncDisc();
      }
    } else if (!widget.isActive && oldWidget.isActive) {
      // Dispose inactive video decoder to keep 0 MediaCodec overload
      _disposeVideo();
    }
    if (widget.muted != oldWidget.muted && _ctrl != null) {
      _ctrl!.setVolume(widget.muted ? 0.0 : 1.0);
    }
  }

  Future<void> _initVideo() async {
    final url = ApiClient.instance.resolveMediaUrl(widget.post.mediaUrl);
    if (url.isEmpty) {
      if (mounted) setState(() => _hasError = true);
      return;
    }
    final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
    try {
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.setVolume(widget.muted ? 0.0 : 1.0);
      if (!mounted || !widget.isActive) {
        await ctrl.dispose();
        return;
      }
      await ctrl.play();
      setState(() {
        _ctrl = ctrl;
        _ready = true;
        _hasError = false;
      });
      _syncDisc();
    } catch (_) {
      await ctrl.dispose();
      if (mounted) setState(() => _hasError = true);
    }
  }

  void _disposeVideo() {
    _discCtrl.stop();
    final old = _ctrl;
    _ctrl = null;
    if (mounted) setState(() => _ready = false);
    old?.dispose();
  }

  void _syncDisc() {
    if (_ctrl != null && _ready && _ctrl!.value.isPlaying && widget.isActive) {
      if (!_discCtrl.isAnimating) {
        _discCtrl.repeat();
      }
    } else {
      _discCtrl.stop();
    }
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    _heartBurstCtrl.dispose();
    _likeBounceCtrl.dispose();
    _discCtrl.dispose();
    _ctrl?.dispose();
    super.dispose();
  }

  void _togglePlay() {
    if (_ctrl == null || !_ready) return;
    final wasPlaying = _ctrl!.value.isPlaying;
    setState(() {
      if (wasPlaying) {
        _ctrl!.pause();
        _flashIcon = Icons.pause_rounded;
      } else {
        _ctrl!.play();
        _flashIcon = Icons.play_arrow_rounded;
      }
      _showPlayPauseFlash = true;
    });
    _syncDisc();
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 550), () {
      if (mounted) setState(() => _showPlayPauseFlash = false);
    });
  }

  void _handleDoubleTap() {
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.mediumImpact();
    setState(() => _showHeartBurst = true);
    _heartBurstCtrl.forward(from: 0.0);

    if (_myReaction != 'love') {
      _react('love', playHaptics: false);
    } else {
      _likeBounceCtrl.forward(from: 0.0);
    }
  }

  Future<void> _react(String type, {bool playHaptics = true}) async {
    if (playHaptics) {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.mediumImpact();
    }
    _likeBounceCtrl.forward(from: 0.0);

    final prevReaction = _myReaction;
    final prevCount = _reactionsCount;
    setState(() {
      if (_myReaction == type) {
        _myReaction = null;
        if (_reactionsCount > 0) _reactionsCount--;
      } else if (_myReaction == null) {
        _myReaction = type;
        _reactionsCount++;
      } else {
        _myReaction = type;
      }
    });
    try {
      await ApiClient.instance.reactPost(widget.post.id, type);
    } catch (_) {
      if (mounted) {
        setState(() {
          _myReaction = prevReaction;
          _reactionsCount = prevCount;
        });
      }
    }
  }

  Future<void> _toggleSave() async {
    HapticFeedback.selectionClick();
    final prevSaved = _isSaved;
    setState(() => _isSaved = !prevSaved);
    try {
      final saved = await ApiClient.instance.toggleSavePost(widget.post.id);
      if (mounted) setState(() => _isSaved = saved);
    } catch (_) {
      if (mounted) setState(() => _isSaved = prevSaved);
    }
  }

  Future<void> _shareReel() async {
    final messenger = ScaffoldMessenger.of(context);
    _ctrl?.pause();
    _syncDisc();
    try {
      await ApiClient.instance.sharePost(widget.post.id, visibility: 'public');
      if (mounted) setState(() => _sharesCount++);
      widget.onRefresh();
      messenger.showSnackBar(
        const SnackBar(content: Text('Shared to your feed!')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not share reel')),
      );
    }
    if (mounted && widget.isActive) {
      _ctrl?.play();
      _syncDisc();
    }
  }

  void _openComments() {
    _ctrl?.pause();
    _syncDisc();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => PostCommentsSheet(
        postId: widget.post.id,
        currentUser: widget.currentUser,
        reactionsCount: _reactionsCount,
        onAdded: () {
          if (mounted) setState(() => _commentsCount++);
        },
      ),
    ).whenComplete(() {
      if (mounted && widget.isActive) {
        _ctrl?.play();
        _syncDisc();
      }
    });
  }

  void _openMoreSheet() {
    final p = widget.post;
    final messenger = ScaffoldMessenger.of(context);
    _ctrl?.pause();
    _syncDisc();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF18181B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.link_rounded, color: Colors.white),
                title: const Text('Copy Link', style: TextStyle(color: Colors.white)),
                onTap: () {
                  final link = ApiClient.instance.resolveMediaUrl(p.mediaUrl);
                  Clipboard.setData(ClipboardData(text: link));
                  Navigator.pop(sheetCtx);
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Reel link copied to clipboard')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline_rounded, color: Colors.white),
                title: const Text('View Profile', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  widget.onOpenProfile(p.userId);
                },
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() {
      if (mounted && widget.isActive) {
        _ctrl?.play();
        _syncDisc();
      }
    });
  }

  Widget _buildVideoLayer() {
    if (_hasError) {
      return const Center(
        child: Icon(Icons.videocam_off, color: Colors.white54, size: 48),
      );
    }
    if (!_ready || _ctrl == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white70, strokeWidth: 2),
      );
    }
    final size = _ctrl!.value.size;
    final videoWidth = size.width > 0 ? size.width : 9.0;
    final videoHeight = size.height > 0 ? size.height : 16.0;
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: videoWidth,
          height: videoHeight,
          child: VideoPlayer(_ctrl!),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    final authorName = p.author?.displayName ?? 'User #${p.userId}';
    final handle = p.author?.username ?? authorName;
    final isLiked = _myReaction != null;
    final caption = p.caption ?? '';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _togglePlay,
      onDoubleTapDown: (details) => _heartTapPos = details.localPosition,
      onDoubleTap: _handleDoubleTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: Colors.black,
            child: _buildVideoLayer(),
          ),
          // Persistent paused indicator or brief play/pause flash
          if (_ready && _ctrl != null && (!_ctrl!.value.isPlaying || _showPlayPauseFlash))
            IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  opacity: (!_ctrl!.value.isPlaying || _showPlayPauseFlash) ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Colors.black45,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      !_ctrl!.value.isPlaying ? Icons.play_arrow_rounded : _flashIcon,
                      color: Colors.white,
                      size: 46,
                    ),
                  ),
                ),
              ),
            ),
          // Double-tap heart burst
          if (_showHeartBurst)
            Positioned(
              left: (_heartTapPos?.dx ?? MediaQuery.of(context).size.width / 2) - 52,
              top: (_heartTapPos?.dy ?? MediaQuery.of(context).size.height / 2) - 52,
              child: IgnorePointer(
                child: FadeTransition(
                  opacity: _heartOpacity,
                  child: ScaleTransition(
                    scale: _heartScale,
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: KamrupaTheme.dangerRed,
                      size: 104,
                      shadows: [
                        Shadow(color: Colors.black45, blurRadius: 16, offset: Offset(0, 4)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Bottom gradient for readability
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 240,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.82),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Bottom-left Instagram-style info
          Positioned(
            left: 16,
            right: 80,
            bottom: 18,
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => widget.onOpenProfile(p.userId),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: KamrupaTheme.brandGradient,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(1.5),
                            decoration: const BoxDecoration(
                              color: Colors.black,
                              shape: BoxShape.circle,
                            ),
                            child: UserAvatar(
                              url: p.author?.avatarUrl,
                              name: authorName,
                              radius: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '@$handle',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              shadows: _iconShadows,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (caption.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => setState(() => _captionExpanded = !_captionExpanded),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            caption,
                            maxLines: _captionExpanded ? null : 2,
                            overflow: _captionExpanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              height: 1.35,
                              shadows: _iconShadows,
                            ),
                          ),
                          if (!_captionExpanded && caption.length > 72)
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Text(
                                '... more',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  // Translucent audio pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.38),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24, width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.music_note_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Original Audio • $authorName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Right-side Instagram-style action rail
          Positioned(
            right: 12,
            bottom: 18,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: _likeBounceScale,
                    child: _reelAction(
                      icon: isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: isLiked ? KamrupaTheme.dangerRed : Colors.white,
                      label: '$_reactionsCount',
                      onTap: () => _react(_myReaction ?? 'love'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _reelAction(
                    icon: Icons.chat_bubble_outline_rounded,
                    color: Colors.white,
                    label: '$_commentsCount',
                    onTap: _openComments,
                  ),
                  const SizedBox(height: 16),
                  _reelAction(
                    iconWidget: Transform.rotate(
                      angle: -0.35,
                      child: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 28,
                        shadows: _iconShadows,
                      ),
                    ),
                    label: '$_sharesCount',
                    onTap: _shareReel,
                  ),
                  const SizedBox(height: 16),
                  _reelAction(
                    icon: _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: Colors.white,
                    label: _isSaved ? 'Saved' : 'Save',
                    onTap: _toggleSave,
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _openMoreSheet,
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.more_vert_rounded,
                        color: Colors.white,
                        size: 26,
                        shadows: _iconShadows,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Spinning audio disc
                  RotationTransition(
                    turns: _discCtrl,
                    child: Container(
                      width: 34,
                      height: 34,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const SweepGradient(
                          colors: [
                            Color(0xFF1E1E1E),
                            Color(0xFF3A3A3A),
                            Color(0xFF161616),
                            Color(0xFF333333),
                            Color(0xFF1E1E1E),
                          ],
                        ),
                        border: Border.all(color: Colors.white38, width: 1.5),
                      ),
                      child: ClipOval(
                        child: p.author?.avatarUrl != null &&
                                p.author!.avatarUrl!.isNotEmpty
                            ? UserAvatar(
                                url: p.author?.avatarUrl,
                                name: authorName,
                                radius: 10,
                              )
                            : const Icon(
                                Icons.music_note_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Ultra-thin bottom progress bar
          if (_ready && _ctrl != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SizedBox(
                height: 2.5,
                child: VideoProgressIndicator(
                  _ctrl!,
                  allowScrubbing: true,
                  padding: EdgeInsets.zero,
                  colors: const VideoProgressColors(
                    playedColor: Colors.white,
                    bufferedColor: Colors.white24,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _reelAction({
    IconData? icon,
    Widget? iconWidget,
    Color color = Colors.white,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          iconWidget ??
              Icon(
                icon,
                color: color,
                size: 30,
                shadows: _iconShadows,
              ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              shadows: _iconShadows,
            ),
          ),
        ],
      ),
    );
  }
}
