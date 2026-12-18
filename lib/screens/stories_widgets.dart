import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/avatar.dart';

class StoriesBar extends StatelessWidget {
  final UserModel currentUser;
  final List<StoryModel> stories;
  final VoidCallback onRefresh;

  const StoriesBar({
    super.key,
    required this.currentUser,
    required this.stories,
    required this.onRefresh,
  });

  void _openAddStoryChooser(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Create Story',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Choose what type of story you want to share',
                style: TextStyle(color: KamrupaTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 14),
              _chooserTile(
                icon: Icons.text_fields_rounded,
                color: Colors.deepPurple,
                title: 'Text Story',
                subtitle: 'Add styled text, background colors & emojis',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => StoryStudioScreen(
                        initialMode: 'text',
                        onPublished: onRefresh,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              _chooserTile(
                icon: Icons.photo_library_rounded,
                color: KamrupaTheme.fbBlue,
                title: 'Photo Story',
                subtitle: 'Crop, rotate, filters, draggable text & emojis',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => StoryStudioScreen(
                        initialMode: 'photo',
                        onPublished: onRefresh,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              _chooserTile(
                icon: Icons.videocam_rounded,
                color: KamrupaTheme.fbGreen,
                title: 'Video Story',
                subtitle: 'Auto-trims to 30s • Max 100 MB • Filters, text & emojis',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => StoryStudioScreen(
                        initialMode: 'video',
                        onPublished: onRefresh,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chooserTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: KamrupaTheme.bgGray,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: color.withValues(alpha: 0.14),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    Text(
                      subtitle,
                      style: const TextStyle(color: KamrupaTheme.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: KamrupaTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 196,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 10),
      color: Colors.white,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: stories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (ctx, idx) {
          if (idx == 0) {
            return GestureDetector(
              onTap: () => _openAddStoryChooser(context),
              child: Container(
                width: 108,
                decoration: BoxDecoration(
                  color: KamrupaTheme.bgGray,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: KamrupaTheme.borderGray),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    UserAvatar(url: currentUser.avatarUrl, name: currentUser.displayName, radius: 24),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(color: KamrupaTheme.fbBlue, shape: BoxShape.circle),
                      child: const Icon(Icons.add, color: Colors.white, size: 18),
                    ),
                    const SizedBox(height: 6),
                    const Text('Add story', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            );
          }
          final s = stories[idx - 1];
          final media = ApiClient.instance.resolveMediaUrl(s.mediaUrl);
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => StoryViewerScreen(
                  stories: stories,
                  initialIndex: idx - 1,
                  currentUser: currentUser,
                  onChanged: onRefresh,
                ),
              ),
            ),
            child: Container(
              width: 108,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: KamrupaTheme.fbBlue, width: 2),
                color: Colors.black,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (s.isVideo)
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: const Center(
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
                        ),
                      ),
                    )
                  else
                    Image.network(
                      media,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(Icons.broken_image_outlined, color: Colors.white54),
                      ),
                    ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.65),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: UserAvatar(
                      url: s.userId == currentUser.id ? currentUser.avatarUrl : null,
                      name: s.userId == currentUser.id
                          ? currentUser.displayName
                          : (s.authorUsername ?? 'U'),
                      radius: 14,
                    ),
                  ),
                  Positioned(
                    bottom: 6,
                    left: 6,
                    right: 6,
                    child: Text(
                      s.userId == currentUser.id
                          ? 'Story by Me'
                          : (s.authorUsername ?? 'User'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StoryGradient {
  final String name;
  final List<Color> colors;
  const _StoryGradient(this.name, this.colors);
}

class _CanvasElement {
  final String id;
  String text;
  bool isEmoji;
  bool isMusic;
  String? subtitle;
  String? artworkUrl;
  Offset offset;
  double scale = 1.0;
  double rotation = 0.0;
  Color color;
  Color bgColor;
  String styleName; // 'Classic' | 'Modern' | 'Neon' | 'Outline'

  _CanvasElement({
    required this.id,
    required this.text,
    required this.isEmoji,
    this.isMusic = false,
    this.subtitle,
    this.artworkUrl,
    this.offset = Offset.zero,
    this.color = Colors.white,
    this.bgColor = Colors.transparent,
    this.styleName = 'Modern',
  });
}

class StoryStudioScreen extends StatefulWidget {
  final String initialMode; // 'text' | 'photo' | 'video'
  final VoidCallback onPublished;

  const StoryStudioScreen({
    super.key,
    this.initialMode = 'photo',
    required this.onPublished,
  });

  @override
  State<StoryStudioScreen> createState() => _StoryStudioScreenState();
}

class _StoryStudioScreenState extends State<StoryStudioScreen> {
  static const int _maxVideoBytes = 100 * 1024 * 1024; // 100 MB
  static const int _maxVideoSeconds = 30;

  final _picker = ImagePicker();
  final _canvasKey = GlobalKey();
  final _textCtrl = TextEditingController();
  final _textFocus = FocusNode();

  late String _mode; // 'text' | 'photo' | 'video'
  String? _filePath;
  VideoPlayerController? _videoCtrl;
  VoidCallback? _videoTrimListener;
  bool _videoReady = false;
  bool _videoTrimmedTo30s = false;
  bool _seekingTrimLoop = false;

  double _aspectRatio = 9 / 16;
  int _rotationQuarters = 0;
  String _filterName = 'Normal';
  int _gradientIndex = 0;

  // Active bottom drawer: 'none' | 'palette' | 'crop'
  String _activeTray = 'none';

  // Overlay text editor state
  bool _editingText = false;
  String? _editingElementId;
  Color _draftTextColor = Colors.white;
  Color _draftTextBg = Colors.transparent;
  String _draftTextStyle = 'Modern'; // Classic | Modern | Neon | Outline

  // Unified draggable/scalable/rotatable text & emoji elements
  final List<_CanvasElement> _elements = [];
  int _nextId = 1;

  // Gesture tracking for drag, pinch, rotate, and trash drop-zone
  String? _activeDragId;
  double _gestureBaseScale = 1.0;
  double _gestureBaseRotation = 0.0;
  bool _isOverTrash = false;

  bool _publishing = false;
  String? _publishStatus;
  Map<String, dynamic>? _selectedMusic;

  static const _storyGradients = <_StoryGradient>[
    _StoryGradient('Kamrupa Blue', [Color(0xFF1877F2), Color(0xFF0A4DA2)]),
    _StoryGradient('Brahmaputra Sunset', [Color(0xFFFF512F), Color(0xFFDD2476)]),
    _StoryGradient('Kaziranga Emerald', [Color(0xFF0F766E), Color(0xFF10B981)]),
    _StoryGradient('Bihu Gold', [Color(0xFFF59E0B), Color(0xFFB45309)]),
    _StoryGradient('Muga Silk', [Color(0xFF833AB4), Color(0xFFE1306C), Color(0xFFFCAF45)]),
    _StoryGradient('Midnight Assam', [Color(0xFF0F172A), Color(0xFF312E81)]),
    _StoryGradient('Tea Garden', [Color(0xFF134E5E), Color(0xFF71B280)]),
    _StoryGradient('Crimson Berry', [Color(0xFF991B1B), Color(0xFFEC4899)]),
  ];

  static const _textColors = <Color>[
    Colors.white,
    Colors.black,
    Color(0xFFFACC15),
    Color(0xFF38BDF8),
    Color(0xFFF472B6),
    Color(0xFF4ADE80),
    Color(0xFFFB7185),
    Color(0xFFA78BFA),
  ];

  static const _textStyles = <String>['Classic', 'Modern', 'Neon', 'Outline'];

  static const _stickerEmojis = <String>[
    '🔥', '❤️', '😂', '😍', '🎉', '🙌', '✨', '💯',
    '🥳', '🤩', '🫶', '🙏', '👏', '💥', '🌟', '💫',
    '🎶', '🎵', '📸', '🎬', '☕', '🌿', '🌺', '🦏',
    '🌈', '☀️', '🌙', '⚡', '🦋', '👑', '🏆', '💬',
  ];

  static const _filters = <String, List<double>>{
    'Normal': [
      1, 0, 0, 0, 0,
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0,
    ],
    'Vivid': [
      1.25, 0, 0, 0, 8,
      0, 1.25, 0, 0, 8,
      0, 0, 1.25, 0, 8,
      0, 0, 0, 1, 0,
    ],
    'B&W': [
      0.33, 0.59, 0.11, 0, 0,
      0.33, 0.59, 0.11, 0, 0,
      0.33, 0.59, 0.11, 0, 0,
      0, 0, 0, 1, 0,
    ],
    'Warm': [
      1.15, 0, 0, 0, 15,
      0, 1.02, 0, 0, 5,
      0, 0, 0.85, 0, 0,
      0, 0, 0, 1, 0,
    ],
    'Cool': [
      0.88, 0, 0, 0, 0,
      0, 1.02, 0, 0, 5,
      0, 0, 1.2, 0, 15,
      0, 0, 0, 1, 0,
    ],
  };

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    if (_mode == 'photo') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickPhoto());
    } else if (_mode == 'video') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickVideo());
    }
  }

  @override
  void dispose() {
    _detachVideoController();
    _textCtrl.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  Future<void> _detachVideoController() async {
    final ctrl = _videoCtrl;
    final listener = _videoTrimListener;
    _videoCtrl = null;
    _videoTrimListener = null;
    if (ctrl != null) {
      if (listener != null) {
        ctrl.removeListener(listener);
      }
      await ctrl.dispose();
    }
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (picked == null) return;
    await _detachVideoController();
    if (!mounted) return;
    setState(() {
      _mode = 'photo';
      _filePath = picked.path;
      _videoReady = false;
      _videoTrimmedTo30s = false;
      _rotationQuarters = 0;
      _aspectRatio = 9 / 16;
      _activeTray = 'none';
    });
  }

  Future<void> _pickVideo() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked == null) return;

    final file = File(picked.path);
    final bytes = await file.length();
    if (bytes > _maxVideoBytes) {
      _showMsg('Video size must be 100 MB or less.');
      return;
    }

    final ctrl = VideoPlayerController.file(file);
    bool trimmed = false;
    try {
      await ctrl.initialize();
      trimmed = ctrl.value.duration > const Duration(seconds: _maxVideoSeconds);
      await ctrl.setLooping(true);
      await ctrl.play();
    } catch (_) {
      await ctrl.dispose();
      _showMsg('Could not load selected video.');
      return;
    }

    await _detachVideoController();
    if (!mounted) {
      await ctrl.dispose();
      return;
    }

    VoidCallback? trimListener;
    if (trimmed) {
      trimListener = () {
        if (!ctrl.value.isInitialized || _seekingTrimLoop) return;
        if (ctrl.value.position >= const Duration(seconds: _maxVideoSeconds)) {
          _seekingTrimLoop = true;
          ctrl.seekTo(Duration.zero).whenComplete(() {
            _seekingTrimLoop = false;
          });
        }
      };
      ctrl.addListener(trimListener);
    }

    setState(() {
      _mode = 'video';
      _filePath = picked.path;
      _videoCtrl = ctrl;
      _videoTrimListener = trimListener;
      _videoReady = true;
      _videoTrimmedTo30s = trimmed;
      _rotationQuarters = 0;
      _aspectRatio = 9 / 16;
      _activeTray = 'none';
    });
  }

  void _openTextEditor({_CanvasElement? existing}) {
    setState(() {
      _activeTray = 'none';
      _editingText = true;
      if (existing != null) {
        _editingElementId = existing.id;
        _textCtrl.text = existing.text;
        _draftTextColor = existing.color;
        _draftTextBg = existing.bgColor;
        _draftTextStyle = existing.styleName;
      } else {
        _editingElementId = null;
        _textCtrl.clear();
        _draftTextColor = Colors.white;
        _draftTextBg = Colors.transparent;
        _draftTextStyle = 'Modern';
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _textFocus.requestFocus();
    });
  }

  void _commitTextEditor() {
    final trimmed = _textCtrl.text.trim();
    _textFocus.unfocus();
    setState(() {
      if (_editingElementId != null) {
        final idx = _elements.indexWhere((e) => e.id == _editingElementId);
        if (idx != -1) {
          if (trimmed.isEmpty) {
            _elements.removeAt(idx);
          } else {
            _elements[idx]
              ..text = trimmed
              ..color = _draftTextColor
              ..bgColor = _draftTextBg
              ..styleName = _draftTextStyle;
          }
        }
      } else if (trimmed.isNotEmpty) {
        final offsetStep = (_elements.length % 4) * 14.0 - 20.0;
        _elements.add(
          _CanvasElement(
            id: 'el_${_nextId++}',
            text: trimmed,
            isEmoji: false,
            offset: Offset(0, offsetStep),
            color: _draftTextColor,
            bgColor: _draftTextBg,
            styleName: _draftTextStyle,
          ),
        );
      }
      _editingText = false;
      _editingElementId = null;
    });
  }

  void _cycleDraftTextBg() {
    setState(() {
      if (_draftTextBg == Colors.transparent) {
        _draftTextBg = Colors.black.withValues(alpha: 0.65);
      } else if (_draftTextBg == Colors.black.withValues(alpha: 0.65)) {
        _draftTextBg = Colors.white.withValues(alpha: 0.92);
        if (_draftTextColor == Colors.white) _draftTextColor = Colors.black;
      } else if (_draftTextBg == Colors.white.withValues(alpha: 0.92)) {
        _draftTextBg = KamrupaTheme.fbBlue;
        if (_draftTextColor == Colors.black) _draftTextColor = Colors.white;
      } else {
        _draftTextBg = Colors.transparent;
        if (_draftTextColor == Colors.black) _draftTextColor = Colors.white;
      }
    });
  }

  Future<void> _openMusicSheet() async {
    setState(() => _activeTray = 'none');
    final wasPlayingVideo = _mode == 'video' && (_videoCtrl?.value.isPlaying ?? false);
    if (wasPlayingVideo) {
      await _videoCtrl?.pause();
    }
    if (!mounted) return;
    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1D1F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _MusicPickerSheet(
        initialSelectedId: _selectedMusic?['id']?.toString(),
      ),
    );
    if (!mounted) return;
    if (wasPlayingVideo && _mode == 'video') {
      await _videoCtrl?.play();
    }
    if (selected != null) {
      _selectMusic(selected);
    }
  }

  void _selectMusic(Map<String, dynamic> song) {
    setState(() {
      _selectedMusic = song;
      _elements.removeWhere((e) => e.isMusic);
      _elements.add(
        _CanvasElement(
          id: 'el_${_nextId++}',
          text: (song['title'] ?? 'Unknown Track').toString(),
          subtitle: (song['artist'] ?? '').toString(),
          artworkUrl: (song['artwork_url'] ?? '').toString(),
          isEmoji: false,
          isMusic: true,
          offset: const Offset(0, 110),
        ),
      );
    });
  }

  void _clearMusic() {
    setState(() {
      _selectedMusic = null;
      _elements.removeWhere((e) => e.isMusic);
    });
  }

  void _openStickerSheet() {
    setState(() => _activeTray = 'none');
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1C1D1F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Stickers',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _stickerEmojis.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemBuilder: (_, i) {
                  final emoji = _stickerEmojis[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        final shift = (_elements.length % 5) * 12.0 - 24.0;
                        _elements.add(
                          _CanvasElement(
                            id: 'el_${_nextId++}',
                            text: emoji,
                            isEmoji: true,
                            offset: Offset(shift, -shift),
                          ),
                        );
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(emoji, style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _cycleAspectRatio() {
    setState(() {
      if ((_aspectRatio - 9 / 16).abs() < 0.01) {
        _aspectRatio = 1.0;
      } else if ((_aspectRatio - 1.0).abs() < 0.01) {
        _aspectRatio = 4 / 5;
      } else {
        _aspectRatio = 9 / 16;
      }
    });
  }

  String get _aspectRatioLabel {
    if ((_aspectRatio - 1.0).abs() < 0.01) return '1:1';
    if ((_aspectRatio - 4 / 5).abs() < 0.01) return '4:5';
    return '9:16';
  }

  Future<String?> _captureCanvasPng() async {
    try {
      FocusScope.of(context).unfocus();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final boundary = _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null || !boundary.hasSize || boundary.size.isEmpty) {
        return null;
      }
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;
      final outFile = File(
        '${Directory.systemTemp.path}/kamrupa_story_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await outFile.writeAsBytes(byteData.buffer.asUint8List());
      return outFile.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _publish() async {
    final hasText = _elements.any((e) => !e.isEmoji && e.text.trim().isNotEmpty);
    if (_mode == 'text' && !hasText && _elements.isEmpty) {
      _showMsg('Write something or add a sticker first.');
      return;
    }
    if ((_mode == 'photo' || _mode == 'video') && _filePath == null) {
      _showMsg('Please select media first.');
      return;
    }

    setState(() {
      _publishing = true;
      _publishStatus = null;
      _activeTray = 'none';
    });
    String? tempPngPath;
    try {
      String uploadPath;
      if (_mode == 'video') {
        await _videoCtrl?.pause();
        uploadPath = _filePath!;
      } else {
        final pngPath = await _captureCanvasPng();
        if (pngPath != null) {
          tempPngPath = pngPath;
          uploadPath = pngPath;
        } else if (_filePath != null) {
          uploadPath = _filePath!;
        } else {
          throw ApiException('Could not render text story image');
        }
      }

      final up = await ApiClient.instance.uploadFile(
        '/posts/upload',
        uploadPath,
        queryParams: _mode == 'video' ? const {'max_seconds': '30'} : null,
      );
      final mediaUrl = (up['url'] ?? '') as String;
      if (mediaUrl.isEmpty) throw ApiException('Upload failed');

      var finalMediaUrl = mediaUrl;
      if (_selectedMusic != null) {
        final previewUrl = (_selectedMusic!['preview_url'] ?? '').toString();
        if (previewUrl.isNotEmpty) {
          if (mounted) setState(() => _publishStatus = 'Adding music...');
          final mergedUrl = await ApiClient.instance.mergeStoryMusic(
            mediaUrl: mediaUrl,
            musicUrl: previewUrl,
            durationSec: _mode == 'video' ? 30 : 15,
          );
          if (mergedUrl.isEmpty) {
            throw ApiException('Failed to add music to story');
          }
          finalMediaUrl = mergedUrl;
        }
      }

      final captionParts = _elements
          .where((e) => !e.isMusic)
          .map((e) => e.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      await ApiClient.instance.createStory(
        finalMediaUrl,
        caption: captionParts.isEmpty ? null : captionParts.join(' '),
      );
      if (!mounted) return;
      widget.onPublished();
      Navigator.pop(context);
    } catch (e) {
      _showMsg(e.toString().replaceFirst('ApiException: ', ''));
    } finally {
      if (tempPngPath != null) {
        try {
          final tmp = File(tempPngPath);
          if (await tmp.exists()) await tmp.delete();
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _publishing = false;
          _publishStatus = null;
        });
      }
    }
  }

  TextStyle _buildStyledTextStyle({
    required String styleName,
    required Color color,
    required double fontSize,
  }) {
    switch (styleName) {
      case 'Classic':
        return TextStyle(
          color: color,
          fontSize: fontSize,
          fontFamily: 'serif',
          fontWeight: FontWeight.w700,
          height: 1.25,
        );
      case 'Neon':
        return TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1.25,
          shadows: [
            Shadow(color: color.withValues(alpha: 0.9), blurRadius: 14),
            Shadow(color: color.withValues(alpha: 0.65), blurRadius: 28),
          ],
        );
      case 'Outline':
        return TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          height: 1.25,
          shadows: const [
            Shadow(color: Colors.black, blurRadius: 2, offset: Offset(-1.5, -1.5)),
            Shadow(color: Colors.black, blurRadius: 2, offset: Offset(1.5, -1.5)),
            Shadow(color: Colors.black, blurRadius: 2, offset: Offset(1.5, 1.5)),
            Shadow(color: Colors.black, blurRadius: 2, offset: Offset(-1.5, 1.5)),
          ],
        );
      case 'Modern':
      default:
        return TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          height: 1.25,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCanvas = _mode == 'text' || _filePath != null;
    final gradient = _storyGradients[_gradientIndex];
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full-bleed dark-backed 9:16 canvas
            Center(
              child: !hasCanvas
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _mode == 'video' ? Icons.videocam_rounded : Icons.photo_library_rounded,
                            color: Colors.white70,
                            size: 42,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _mode == 'video' ? _pickVideo : _pickPhoto,
                          icon: Icon(_mode == 'video' ? Icons.videocam_rounded : Icons.photo_library_rounded),
                          label: Text(_mode == 'video' ? 'Select Video (<=100MB)' : 'Select Photo'),
                          style: FilledButton.styleFrom(
                            backgroundColor: KamrupaTheme.fbBlue,
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ],
                    )
                  : RepaintBoundary(
                      key: _canvasKey,
                      child: AspectRatio(
                        aspectRatio: _aspectRatio,
                        child: Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: _mode == 'text' ? null : Colors.black,
                            gradient: _mode == 'text'
                                ? LinearGradient(
                                    colors: gradient.colors,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (_mode == 'photo' && _filePath != null)
                                ColorFiltered(
                                  colorFilter: ColorFilter.matrix(_filters[_filterName]!),
                                  child: RotatedBox(
                                    quarterTurns: _rotationQuarters,
                                    child: Image.file(
                                      File(_filePath!),
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: double.infinity,
                                    ),
                                  ),
                                ),
                              if (_mode == 'video' && _videoReady && _videoCtrl != null)
                                ColorFiltered(
                                  colorFilter: ColorFilter.matrix(_filters[_filterName]!),
                                  child: RotatedBox(
                                    quarterTurns: _rotationQuarters,
                                    child: FittedBox(
                                      fit: BoxFit.cover,
                                      child: SizedBox(
                                        width: _videoCtrl!.value.size.width > 0
                                            ? _videoCtrl!.value.size.width
                                            : 720,
                                        height: _videoCtrl!.value.size.height > 0
                                            ? _videoCtrl!.value.size.height
                                            : 1280,
                                        child: VideoPlayer(_videoCtrl!),
                                      ),
                                    ),
                                  ),
                                ),
                              // Hint for empty text story
                              if (_mode == 'text' && _elements.isEmpty && !_editingText)
                                GestureDetector(
                                  onTap: () => _openTextEditor(),
                                  child: Text(
                                    'Tap to type...',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.65),
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              // Draggable, pinch-zoomable, rotatable text & emoji elements
                              for (final el in _elements)
                                Transform.translate(
                                  offset: el.offset,
                                  child: Transform.rotate(
                                    angle: el.rotation,
                                    child: Transform.scale(
                                      scale: el.scale,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        onTap: el.isEmoji
                                            ? null
                                            : (el.isMusic
                                                ? _openMusicSheet
                                                : () => _openTextEditor(existing: el)),
                                        onScaleStart: (_) {
                                          _gestureBaseScale = el.scale;
                                          _gestureBaseRotation = el.rotation;
                                          setState(() {
                                            _activeDragId = el.id;
                                            _isOverTrash = false;
                                          });
                                        },
                                        onScaleUpdate: (details) {
                                          final overTrash = details.focalPoint.dy >= screenSize.height - 135;
                                          setState(() {
                                            el.offset += details.focalPointDelta;
                                            el.scale = (_gestureBaseScale * details.scale).clamp(0.4, 4.0);
                                            el.rotation = _gestureBaseRotation + details.rotation;
                                            _isOverTrash = overTrash;
                                          });
                                        },
                                        onScaleEnd: (_) {
                                          setState(() {
                                            if (_isOverTrash) {
                                              _elements.removeWhere((item) => item.id == el.id);
                                            }
                                            _activeDragId = null;
                                            _isOverTrash = false;
                                          });
                                        },
                                        child: el.isEmoji
                                            ? Padding(
                                                padding: const EdgeInsets.all(6),
                                                child: Text(
                                                  el.text,
                                                  style: const TextStyle(fontSize: 44),
                                                ),
                                              )
                                            : el.isMusic
                                                ? _buildMusicSticker(el)
                                                : Container(
                                                    constraints: const BoxConstraints(maxWidth: 280),
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 8,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: el.bgColor,
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                    child: Text(
                                                      el.text,
                                                      textAlign: TextAlign.center,
                                                      style: _buildStyledTextStyle(
                                                        styleName: el.styleName,
                                                        color: el.color,
                                                        fontSize: _mode == 'text' ? 26 : 22,
                                                      ),
                                                    ),
                                                  ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),

            // Top floating bar: Close (X) on left, Auto-trim badge, Share pill on right
            if (!_editingText)
              Positioned(
                top: 10,
                left: 14,
                right: 14,
                child: Row(
                  children: [
                    _floatingCircleButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onTap: _publishing ? null : () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    if (_mode == 'video' && _videoTrimmedTo30s)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.58),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.content_cut_rounded, color: Colors.amberAccent, size: 14),
                            SizedBox(width: 5),
                            Text(
                              'Auto-trimmed to 30s',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Spacer(),
                    if (hasCanvas && (_mode == 'photo' || _mode == 'video')) ...[
                      _floatingCircleButton(
                        icon: _mode == 'video'
                            ? Icons.video_library_outlined
                            : Icons.photo_library_outlined,
                        tooltip: _mode == 'video' ? 'Change video' : 'Change photo',
                        onTap: _publishing ? null : (_mode == 'video' ? _pickVideo : _pickPhoto),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (hasCanvas)
                      FilledButton(
                        onPressed: _publishing ? null : _publish,
                        style: FilledButton.styleFrom(
                          backgroundColor: KamrupaTheme.fbBlue,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        ),
                        child: _publishing
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  if (_publishStatus != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      _publishStatus!,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ],
                              )
                            : const Text(
                                'Share',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                              ),
                      ),
                  ],
                ),
              ),

            // Selected Music floating pill near top
            if (hasCanvas && !_editingText && _selectedMusic != null)
              Positioned(
                top: 64,
                left: 14,
                right: 76,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.68),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: GestureDetector(
                            onTap: _openMusicSheet,
                            child: Text(
                              '🎵 ${(_selectedMusic!['title'] ?? '').toString()} • ${(_selectedMusic!['artist'] ?? '').toString()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: _clearMusic,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Right-side floating vertical tool rail
            if (hasCanvas && !_editingText && _activeDragId == null)
              Positioned(
                top: 76,
                right: 14,
                child: Column(
                  children: [
                    _railButton(
                      label: 'Text',
                      customIcon: const Text(
                        'Aa',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      onTap: () => _openTextEditor(),
                    ),
                    const SizedBox(height: 12),
                    _railButton(
                      label: 'Stickers',
                      icon: Icons.emoji_emotions_outlined,
                      onTap: _openStickerSheet,
                    ),
                    const SizedBox(height: 12),
                    _railButton(
                      label: 'Music',
                      icon: Icons.music_note_rounded,
                      active: _selectedMusic != null,
                      onTap: _openMusicSheet,
                    ),
                    const SizedBox(height: 12),
                    _railButton(
                      label: _mode == 'text' ? 'Bg' : 'Filters',
                      icon: Icons.palette_outlined,
                      active: _activeTray == 'palette',
                      onTap: () => setState(() {
                        _activeTray = _activeTray == 'palette' ? 'none' : 'palette';
                      }),
                    ),
                    if (_mode == 'photo' || _mode == 'video') ...[
                      const SizedBox(height: 12),
                      _railButton(
                        label: 'Crop',
                        icon: Icons.crop_rotate_rounded,
                        active: _activeTray == 'crop',
                        onTap: () => setState(() {
                          _activeTray = _activeTray == 'crop' ? 'none' : 'crop';
                        }),
                      ),
                    ],
                  ],
                ),
              ),

            // Compact floating bottom tray for Bg gradients / Photo-Video Filters / Crop & Rotate
            if (hasCanvas && !_editingText && _activeDragId == null && _activeTray != 'none')
              Positioned(
                left: 16,
                right: 16,
                bottom: 20,
                child: _buildFloatingTray(),
              ),

            // Floating bottom-center Trash drop-zone when actively dragging an item
            if (_activeDragId != null)
              Positioned(
                bottom: 28,
                left: 0,
                right: 0,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: EdgeInsets.symmetric(
                      horizontal: _isOverTrash ? 22 : 18,
                      vertical: _isOverTrash ? 12 : 10,
                    ),
                    decoration: BoxDecoration(
                      color: _isOverTrash
                          ? Colors.redAccent.withValues(alpha: 0.92)
                          : Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: _isOverTrash ? Colors.white : Colors.white38,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isOverTrash ? Icons.delete_forever_rounded : Icons.delete_outline_rounded,
                          color: Colors.white,
                          size: _isOverTrash ? 24 : 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isOverTrash ? 'Release to remove' : 'Drag here to remove',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Facebook-style inline/overlay text editor
            if (_editingText) _buildTextEditorOverlay(context),
          ],
        ),
      ),
    );
  }

  Widget _floatingCircleButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.5),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }

  Widget _railButton({
    required String label,
    IconData? icon,
    Widget? customIcon,
    bool active = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: active
                  ? KamrupaTheme.fbBlue
                  : Colors.black.withValues(alpha: 0.52),
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? Colors.white : Colors.white24,
                width: 1.2,
              ),
            ),
            child: Center(
              child: customIcon ?? Icon(icon, color: Colors.white, size: 21),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingTray() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: _activeTray == 'crop'
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _trayPill(
                  icon: Icons.aspect_ratio_rounded,
                  label: 'Ratio: $_aspectRatioLabel',
                  onTap: _cycleAspectRatio,
                ),
                _trayPill(
                  icon: Icons.rotate_right_rounded,
                  label: 'Rotate 90°',
                  onTap: () => setState(() => _rotationQuarters = (_rotationQuarters + 1) % 4),
                ),
              ],
            )
          : _mode == 'text'
              ? SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _storyGradients.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final g = _storyGradients[i];
                      final selected = i == _gradientIndex;
                      return GestureDetector(
                        onTap: () => setState(() => _gradientIndex = i),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: g.colors),
                            border: Border.all(
                              color: selected ? Colors.white : Colors.white38,
                              width: selected ? 3 : 1.2,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                )
              : SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final name = _filters.keys.elementAt(i);
                      final selected = _filterName == name;
                      return ChoiceChip(
                        label: Text(name),
                        selected: selected,
                        onSelected: (_) => setState(() => _filterName = name),
                        selectedColor: KamrupaTheme.fbBlue,
                        backgroundColor: Colors.white12,
                        labelStyle: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                        side: BorderSide.none,
                        showCheckmark: false,
                      );
                    },
                  ),
                ),
    );
  }

  Widget _trayPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white12,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextEditorOverlay(BuildContext context) {
    final kbHeight = MediaQuery.of(context).viewInsets.bottom;
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.72),
        padding: EdgeInsets.only(bottom: kbHeight),
        child: Column(
          children: [
            // Top bar: font style cycle, text BG pill toggle, Done
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final style in _textStyles) ...[
                            GestureDetector(
                              onTap: () => setState(() => _draftTextStyle = style),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _draftTextStyle == style
                                      ? Colors.white
                                      : Colors.white12,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  style,
                                  style: TextStyle(
                                    color: _draftTextStyle == style
                                        ? Colors.black
                                        : Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: _cycleDraftTextBg,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _draftTextBg != Colors.transparent
                            ? KamrupaTheme.fbBlue
                            : Colors.white12,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.format_color_fill_rounded, color: Colors.white, size: 15),
                          SizedBox(width: 4),
                          Text(
                            'BG',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _commitTextEditor,
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Centered live-styled text input
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: _draftTextBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: _textCtrl,
                      focusNode: _textFocus,
                      maxLines: null,
                      textAlign: TextAlign.center,
                      cursorColor: Colors.white,
                      style: _buildStyledTextStyle(
                        styleName: _draftTextStyle,
                        color: _draftTextColor,
                        fontSize: 26,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Start typing...',
                        hintStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Bottom color dots
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _textColors.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final c = _textColors[i];
                    final selected = _draftTextColor == c;
                    return GestureDetector(
                      onTap: () => setState(() => _draftTextColor = c),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: selected ? 3 : 1,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMusicSticker(_CanvasElement el) {
    final art = el.artworkUrl ?? '';
    return Container(
      constraints: const BoxConstraints(maxWidth: 250),
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: art.isNotEmpty
                ? Image.network(
                    art,
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _musicArtFallback(38),
                  )
                : _musicArtFallback(38),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  el.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                if ((el.subtitle ?? '').isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    el.subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.graphic_eq_rounded, color: Colors.white70, size: 18),
        ],
      ),
    );
  }

  Widget _musicArtFallback(double size) {
    return Container(
      width: size,
      height: size,
      color: Colors.white.withValues(alpha: 0.12),
      child: const Icon(Icons.music_note_rounded, color: Colors.white70, size: 20),
    );
  }
}

class _MusicPickerSheet extends StatefulWidget {
  final String? initialSelectedId;

  const _MusicPickerSheet({this.initialSelectedId});

  @override
  State<_MusicPickerSheet> createState() => _MusicPickerSheetState();
}

class _MusicPickerSheetState extends State<_MusicPickerSheet> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _songs = [];
  bool _loading = true;
  String? _error;

  VideoPlayerController? _previewCtrl;
  String? _playingId;
  String? _loadingPreviewId;

  @override
  void initState() {
    super.initState();
    _fetchSongs('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    final ctrl = _previewCtrl;
    _previewCtrl = null;
    ctrl?.dispose();
    super.dispose();
  }

  Future<void> _disposePreview() async {
    final ctrl = _previewCtrl;
    _previewCtrl = null;
    _playingId = null;
    if (ctrl != null) {
      await ctrl.dispose();
    }
  }

  Future<void> _fetchSongs(String query) async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await ApiClient.instance.searchMusic(q: query);
      if (!mounted) return;
      setState(() {
        _songs = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('ApiException: ', '');
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetchSongs(value);
    });
  }

  Future<void> _togglePreview(Map<String, dynamic> song) async {
    final id = (song['id'] ?? '').toString();
    final previewUrl = (song['preview_url'] ?? '').toString();
    if (previewUrl.isEmpty) return;

    if (_playingId == id && _previewCtrl != null) {
      if (_previewCtrl!.value.isPlaying) {
        await _previewCtrl!.pause();
      } else {
        await _previewCtrl!.play();
      }
      if (mounted) setState(() {});
      return;
    }

    setState(() => _loadingPreviewId = id);
    await _disposePreview();
    if (!mounted) return;

    final ctrl = VideoPlayerController.networkUrl(Uri.parse(previewUrl));
    try {
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.play();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _previewCtrl = ctrl;
        _playingId = id;
        _loadingPreviewId = null;
      });
    } catch (_) {
      await ctrl.dispose();
      if (!mounted) return;
      setState(() => _loadingPreviewId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final sheetHeight = MediaQuery.of(context).size.height * 0.74;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: sheetHeight,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    const Icon(Icons.music_note_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Music',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  textInputAction: TextInputAction.search,
                  onChanged: _onSearchChanged,
                  onSubmitted: (v) {
                    _debounce?.cancel();
                    _fetchSongs(v);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search songs, artists...',
                    hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
                    prefixIcon: const Icon(Icons.search_rounded, color: Colors.white54, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              _fetchSongs('');
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear_rounded, color: Colors.white54, size: 18),
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.08),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: KamrupaTheme.fbBlue, width: 1.2),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white70),
                      )
                    : _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.wifi_off_rounded, color: Colors.white38, size: 36),
                                  const SizedBox(height: 10),
                                  Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                  const SizedBox(height: 12),
                                  TextButton(
                                    onPressed: () => _fetchSongs(_searchCtrl.text),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : _songs.isEmpty
                            ? const Center(
                                child: Text(
                                  'No songs found.',
                                  style: TextStyle(color: Colors.white54, fontSize: 14),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                                itemCount: _songs.length,
                                itemBuilder: (_, i) {
                                  final song = _songs[i];
                                  final id = (song['id'] ?? '').toString();
                                  final title = (song['title'] ?? 'Unknown').toString();
                                  final artist = (song['artist'] ?? '').toString();
                                  final artworkUrl = (song['artwork_url'] ?? '').toString();
                                  final isSelected = widget.initialSelectedId == id;
                                  final isPlaying = _playingId == id && (_previewCtrl?.value.isPlaying ?? false);
                                  final isLoadingPreview = _loadingPreviewId == id;

                                  return ListTile(
                                    onTap: () => Navigator.pop(context, song),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    tileColor: isSelected
                                        ? KamrupaTheme.fbBlue.withValues(alpha: 0.18)
                                        : null,
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: artworkUrl.isNotEmpty
                                          ? Image.network(
                                              artworkUrl,
                                              width: 48,
                                              height: 48,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) => _artPlaceholder(),
                                            )
                                          : _artPlaceholder(),
                                    ),
                                    title: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Text(
                                      artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    trailing: IconButton(
                                      onPressed: isLoadingPreview ? null : () => _togglePreview(song),
                                      icon: isLoadingPreview
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white70,
                                              ),
                                            )
                                          : Icon(
                                              isPlaying
                                                  ? Icons.pause_circle_filled_rounded
                                                  : Icons.play_circle_filled_rounded,
                                              color: isPlaying ? KamrupaTheme.fbBlue : Colors.white70,
                                              size: 32,
                                            ),
                                    ),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _artPlaceholder() {
    return Container(
      width: 48,
      height: 48,
      color: Colors.white.withValues(alpha: 0.1),
      child: const Icon(Icons.music_note_rounded, color: Colors.white54),
    );
  }
}

class StoryViewerScreen extends StatefulWidget {
  final List<StoryModel> stories;
  final int initialIndex;
  final UserModel? currentUser;
  final VoidCallback? onChanged;

  const StoryViewerScreen({
    super.key,
    required this.stories,
    required this.initialIndex,
    this.currentUser,
    this.onChanged,
  });

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with SingleTickerProviderStateMixin {
  late int _index;
  late AnimationController _progressCtrl;
  final _replyCtrl = TextEditingController();
  final _replyFocus = FocusNode();
  String? _burstEmoji;
  Timer? _burstTimer;
  bool _sendingReply = false;

  VideoPlayerController? _storyVideoCtrl;
  bool _videoLoading = false;
  bool _videoError = false;
  bool _muted = true;
  bool _longPressing = false;
  int _loadToken = 0;

  static const _reactions = [
    ('like', '👍'),
    ('love', '❤️'),
    ('haha', '😂'),
    ('wow', '😮'),
    ('sad', '😢'),
    ('angry', '😡'),
  ];

  @override
  void initState() {
    super.initState();
    _index = widget.stories.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.stories.length - 1);
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _nextStory();
        }
      });
    _replyFocus.addListener(() {
      if (_replyFocus.hasFocus) {
        _pauseStory();
      } else {
        _resumeStory();
      }
    });
    if (widget.stories.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    } else {
      _startStory();
    }
  }

  @override
  void dispose() {
    _loadToken++;
    _burstTimer?.cancel();
    _storyVideoCtrl?.dispose();
    _progressCtrl.dispose();
    _replyCtrl.dispose();
    _replyFocus.dispose();
    super.dispose();
  }

  void _pauseStory() {
    _progressCtrl.stop();
    _storyVideoCtrl?.pause();
  }

  void _resumeStory() {
    if (!mounted || _replyFocus.hasFocus || _longPressing || _videoLoading) return;
    if (_progressCtrl.status != AnimationStatus.completed) {
      _progressCtrl.forward();
    }
    _storyVideoCtrl?.play();
  }

  Future<void> _startStory() async {
    final token = ++_loadToken;
    final oldCtrl = _storyVideoCtrl;
    _storyVideoCtrl = null;
    if (oldCtrl != null) {
      unawaited(oldCtrl.dispose());
    }

    final s = widget.stories[_index];
    if (!s.isVideo) {
      setState(() {
        _videoLoading = false;
        _videoError = false;
      });
      _progressCtrl.duration = const Duration(seconds: 6);
      if (!_replyFocus.hasFocus && !_longPressing) {
        _progressCtrl.forward(from: 0);
      } else {
        _progressCtrl.value = 0;
      }
      return;
    }

    _progressCtrl.stop();
    _progressCtrl.value = 0;
    setState(() {
      _videoLoading = true;
      _videoError = false;
    });

    final url = ApiClient.instance.resolveMediaUrl(s.mediaUrl);
    final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
    try {
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.setVolume(_muted ? 0.0 : 1.0);
      if (!mounted || token != _loadToken) {
        await ctrl.dispose();
        return;
      }
      final rawDur = ctrl.value.duration;
      final clampedMs = rawDur == Duration.zero
          ? 15000
          : rawDur.inMilliseconds.clamp(3000, 30000);
      _progressCtrl.duration = Duration(milliseconds: clampedMs);
      setState(() {
        _storyVideoCtrl = ctrl;
        _videoLoading = false;
      });
      if (!_replyFocus.hasFocus && !_longPressing) {
        await ctrl.play();
        _progressCtrl.forward(from: 0);
      }
    } catch (_) {
      await ctrl.dispose();
      if (!mounted || token != _loadToken) return;
      setState(() {
        _videoLoading = false;
        _videoError = true;
      });
      _progressCtrl.duration = const Duration(seconds: 6);
      if (!_replyFocus.hasFocus && !_longPressing) {
        _progressCtrl.forward(from: 0);
      }
    }
  }

  void _nextStory() {
    if (_index < widget.stories.length - 1) {
      setState(() => _index++);
      _startStory();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  void _prevStory() {
    if (_index > 0) {
      setState(() => _index--);
    }
    _startStory();
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _storyVideoCtrl?.setVolume(_muted ? 0.0 : 1.0);
  }

  Future<void> _sendReaction(String type, String emoji) async {
    final s = widget.stories[_index];
    _burstTimer?.cancel();
    setState(() => _burstEmoji = emoji);
    _burstTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _burstEmoji = null);
    });
    try {
      await ApiClient.instance.reactStory(s.id, type);
    } catch (_) {}
  }

  Future<void> _sendReply() async {
    final text = _replyCtrl.text.trim();
    if (text.isEmpty || _sendingReply) return;
    final s = widget.stories[_index];
    setState(() => _sendingReply = true);
    try {
      await ApiClient.instance.sendMessage(s.userId, 'Replied to your story: $text');
      _replyCtrl.clear();
      _replyFocus.unfocus();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reply sent!'), duration: Duration(seconds: 1)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not send reply')),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingReply = false);
    }
  }

  Future<void> _openStoryMenu(StoryModel s) async {
    _pauseStory();
    final isOwn = widget.currentUser != null && s.userId == widget.currentUser!.id;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isOwn) ...[
              ListTile(
                leading: Icon(
                  s.isHighlighted ? Icons.unarchive_outlined : Icons.archive_outlined,
                  color: KamrupaTheme.fbBlue,
                ),
                title: Text(s.isHighlighted ? 'Remove from Archive' : 'Archive story'),
                onTap: () => Navigator.pop(ctx, 'archive'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: KamrupaTheme.dangerRed),
                title: const Text(
                  'Delete story',
                  style: TextStyle(color: KamrupaTheme.dangerRed),
                ),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ],
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Close story'),
              onTap: () => Navigator.pop(ctx, 'close'),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (action == 'close') {
      Navigator.pop(context);
      return;
    }

    if (action == 'archive') {
      try {
        final updated = await ApiClient.instance.toggleHighlightStory(s.id);
        widget.onChanged?.call();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updated.isHighlighted ? 'Story archived' : 'Removed from archive',
            ),
          ),
        );
        if (updated.isHighlighted) {
          Navigator.pop(context);
          return;
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())),
          );
        }
      }
    } else if (action == 'delete') {
      try {
        await ApiClient.instance.deleteStory(s.id);
        widget.onChanged?.call();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Story deleted')),
        );
        Navigator.pop(context);
        return;
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())),
          );
        }
      }
    }

    if (mounted) _resumeStory();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stories.isEmpty) {
      return const Scaffold(backgroundColor: Colors.black);
    }
    final s = widget.stories[_index];
    final url = ApiClient.instance.resolveMediaUrl(s.mediaUrl);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPressStart: (_) {
                  _longPressing = true;
                  _pauseStory();
                },
                onLongPressEnd: (_) {
                  _longPressing = false;
                  _resumeStory();
                },
                onLongPressCancel: () {
                  _longPressing = false;
                  _resumeStory();
                },
                onTapUp: (details) {
                  if (_replyFocus.hasFocus) {
                    _replyFocus.unfocus();
                    return;
                  }
                  final width = MediaQuery.of(context).size.width;
                  if (details.globalPosition.dx < width * 0.3) {
                    _prevStory();
                  } else {
                    _nextStory();
                  }
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: s.isVideo
                          ? _videoError
                              ? const Icon(Icons.videocam_off, color: Colors.white54, size: 48)
                              : _videoLoading || _storyVideoCtrl == null || !_storyVideoCtrl!.value.isInitialized
                                  ? const CircularProgressIndicator(color: Colors.white70, strokeWidth: 2.5)
                                  : AspectRatio(
                                      aspectRatio: _storyVideoCtrl!.value.aspectRatio > 0
                                          ? _storyVideoCtrl!.value.aspectRatio
                                          : 9 / 16,
                                      child: VideoPlayer(_storyVideoCtrl!),
                                    )
                          : Image.network(
                              url,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white54,
                                size: 48,
                              ),
                            ),
                    ),
                    // Top segmented timing bars + author header
                    Positioned(
                      top: 8,
                      left: 10,
                      right: 10,
                      child: Column(
                        children: [
                          AnimatedBuilder(
                            animation: _progressCtrl,
                            builder: (_, _) => Row(
                              children: List.generate(widget.stories.length, (i) {
                                final value = i < _index
                                    ? 1.0
                                    : i == _index
                                        ? _progressCtrl.value
                                        : 0.0;
                                return Expanded(
                                  child: Container(
                                    height: 3,
                                    margin: EdgeInsets.only(right: i < widget.stories.length - 1 ? 4 : 0),
                                    decoration: BoxDecoration(
                                      color: Colors.white24,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                    child: FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: value.clamp(0.0, 1.0),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              UserAvatar(
                                url: widget.currentUser != null &&
                                        s.userId == widget.currentUser!.id
                                    ? widget.currentUser!.avatarUrl
                                    : null,
                                name: widget.currentUser != null &&
                                        s.userId == widget.currentUser!.id
                                    ? widget.currentUser!.displayName
                                    : (s.authorUsername ?? 'U'),
                                radius: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  widget.currentUser != null &&
                                          s.userId == widget.currentUser!.id
                                      ? 'Story by Me'
                                      : '@${s.authorUsername ?? 'user'}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              if (s.isVideo)
                                IconButton(
                                  onPressed: _toggleMute,
                                  icon: Icon(
                                    _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                                    color: Colors.white,
                                  ),
                                  tooltip: _muted ? 'Unmute' : 'Mute',
                                ),
                              IconButton(
                                onPressed: () => _openStoryMenu(s),
                                icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                                tooltip: 'Story options',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_burstEmoji != null)
                      Center(
                        child: Text(_burstEmoji!, style: const TextStyle(fontSize: 72)),
                      ),
                    if (s.caption != null && s.caption!.isNotEmpty)
                      Positioned(
                        bottom: 16,
                        left: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            s.caption!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Facebook-style bottom Message + Reactions bar
            Container(
              color: Colors.black,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white38),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _replyCtrl,
                              focusNode: _replyFocus,
                              style: const TextStyle(color: Colors.white, fontSize: 14),
                              onSubmitted: (_) => _sendReply(),
                              decoration: const InputDecoration(
                                hintText: 'Send message...',
                                hintStyle: TextStyle(color: Colors.white60, fontSize: 13.5),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.symmetric(horizontal: 14),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _sendingReply ? null : _sendReply,
                            icon: const Icon(Icons.send_rounded, color: Colors.white, size: 19),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  for (final (type, emoji) in _reactions)
                    GestureDetector(
                      onTap: () => _sendReaction(type, emoji),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Text(emoji, style: const TextStyle(fontSize: 22)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
