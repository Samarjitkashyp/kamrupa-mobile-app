import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/avatar.dart';
import '../widgets/post_card.dart';
import 'reels_viewer_screen.dart';
import 'stories_widgets.dart';

class FeedScreen extends StatefulWidget {
  final UserModel currentUser;
  final bool reelsOnly;
  final bool savedOnly;
  final bool isActiveTab;
  final ValueChanged<int> onOpenProfile;

  const FeedScreen({
    super.key,
    required this.currentUser,
    this.reelsOnly = false,
    this.savedOnly = false,
    this.isActiveTab = true,
    required this.onOpenProfile,
  });

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List<PostModel> _posts = [];
  List<StoryModel> _stories = [];
  bool _loading = true;
  int? _visibleVideoPostId;
  bool _fullScreenOpen = false;
  Timer? _visTimer;
  final Map<int, GlobalKey> _videoCardKeys = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _visTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant FeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reelsOnly != widget.reelsOnly || oldWidget.savedOnly != widget.savedOnly) {
      _load();
    }
    if (oldWidget.isActiveTab != widget.isActiveTab) {
      if (!widget.isActiveTab) {
        _visTimer?.cancel();
        if (_visibleVideoPostId != null) {
          setState(() => _visibleVideoPostId = null);
        }
      } else {
        _scheduleVisibilityCheck();
      }
    }
  }

  void _scheduleVisibilityCheck() {
    _visTimer?.cancel();
    _visTimer = Timer(const Duration(milliseconds: 140), _updateVisibleVideo);
  }

  void _updateVisibleVideo() {
    if (!mounted || !widget.isActiveTab || _fullScreenOpen) {
      if (_visibleVideoPostId != null && mounted) {
        setState(() => _visibleVideoPostId = null);
      }
      return;
    }

    final screenH = MediaQuery.of(context).size.height;
    const viewTop = 90.0;
    final viewBottom = screenH - 24.0;

    int? bestId;
    double bestOverlap = 0;

    for (final p in _posts) {
      final isVid = (p.mediaType == 'video' || p.mediaType == 'reel') && p.mediaUrl != null;
      if (!isVid) continue;
      final key = _videoCardKeys[p.id];
      final box = key?.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize || !box.attached) continue;

      final pos = box.localToGlobal(Offset.zero);
      final top = pos.dy;
      final bottom = top + box.size.height;
      final overlap = (bottom.clamp(viewTop, viewBottom) - top.clamp(viewTop, viewBottom));
      final minRequired = box.size.height * 0.40;
      if (overlap >= minRequired && overlap > bestOverlap) {
        bestOverlap = overlap;
        bestId = p.id;
      }
    }

    if (bestId != _visibleVideoPostId && mounted) {
      setState(() => _visibleVideoPostId = bestId);
    }
  }

  Future<void> _load() async {
    if (_posts.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      if (widget.savedOnly) {
        final saved = await ApiClient.instance.getSavedPosts();
        if (mounted) setState(() => _posts = saved);
      } else {
        final res = await Future.wait([
          ApiClient.instance.getFeed(reelsOnly: widget.reelsOnly),
          if (!widget.reelsOnly) ApiClient.instance.getStories(),
        ]);
        if (mounted) {
          setState(() {
            _posts = res[0] as List<PostModel>;
            if (!widget.reelsOnly && res.length > 1) {
              _stories = res[1] as List<StoryModel>;
            }
          });
          WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleVisibilityCheck());
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openComposer({String preset = 'text'}) {
    final capCtrl = TextEditingController();
    String mediaType = preset;
    String? mediaUrl;
    String visibility = 'public';
    bool uploading = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  UserAvatar(url: widget.currentUser.avatarUrl, name: widget.currentUser.displayName, radius: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(widget.currentUser.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  DropdownButton<String>(
                    value: visibility,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 'public', child: Text('Public')),
                      DropdownMenuItem(value: 'friends', child: Text('Friends')),
                      DropdownMenuItem(value: 'only_me', child: Text('Only me')),
                    ],
                    onChanged: (v) => setModalState(() => visibility = v ?? 'public'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: capCtrl,
                maxLines: 3,
                decoration: const InputDecoration(hintText: "What's on your mind?"),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: uploading
                        ? null
                        : () async {
                            final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 88);
                            if (f == null) return;
                            setModalState(() => uploading = true);
                            try {
                              final up = await ApiClient.instance.uploadFile('/posts/upload', f.path);
                              if (!ctx.mounted) return;
                              setModalState(() {
                                mediaUrl = up['url'] as String;
                                mediaType = 'image';
                              });
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
                                );
                              }
                            } finally {
                              if (ctx.mounted) setModalState(() => uploading = false);
                            }
                          },
                    icon: const Icon(Icons.photo_outlined),
                    label: const Text('Photo'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: uploading
                        ? null
                        : () async {
                            final f = await ImagePicker().pickVideo(source: ImageSource.gallery);
                            if (f == null) return;
                            setModalState(() => uploading = true);
                            try {
                              final up = await ApiClient.instance.uploadFile('/posts/upload', f.path);
                              if (!ctx.mounted) return;
                              setModalState(() {
                                mediaUrl = up['url'] as String;
                                mediaType = 'reel';
                              });
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
                                );
                              }
                            } finally {
                              if (ctx.mounted) setModalState(() => uploading = false);
                            }
                          },
                    icon: const Icon(Icons.videocam_outlined),
                    label: const Text('Reel / Video'),
                  ),
                  if (uploading) ...[
                    const SizedBox(width: 10),
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  ],
                ],
              ),
              if (mediaUrl != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Media attached ($mediaType)',
                    style: const TextStyle(color: KamrupaTheme.fbBlue, fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: uploading
                    ? null
                    : () async {
                        final cap = capCtrl.text.trim();
                        if (cap.isEmpty && mediaUrl == null) return;
                        Navigator.pop(ctx);
                        try {
                          await ApiClient.instance.createPost({
                            if (cap.isNotEmpty) 'caption': cap,
                            'media_url': ?mediaUrl,
                            'media_type': mediaType,
                            'visibility': visibility,
                          });
                          _load();
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
                            );
                          }
                        }
                      },
                style: FilledButton.styleFrom(backgroundColor: KamrupaTheme.fbBlue),
                child: const Text('Post'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final showComposer = !widget.reelsOnly && !widget.savedOnly;
    final headerCount = showComposer ? 1 : 0;
    final totalCount = headerCount + (_posts.isEmpty ? 1 : _posts.length);

    return RefreshIndicator(
      onRefresh: _load,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n is ScrollUpdateNotification || n is ScrollEndNotification) {
            _scheduleVisibilityCheck();
          }
          return false;
        },
        child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: totalCount,
        itemBuilder: (ctx, idx) {
          if (showComposer && idx == 0) {
            return Column(
              children: [
                StoriesBar(currentUser: widget.currentUser, stories: _stories, onRefresh: _load),
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            UserAvatar(url: widget.currentUser.avatarUrl, name: widget.currentUser.displayName, radius: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: InkWell(
                                onTap: () => _openComposer(),
                                borderRadius: BorderRadius.circular(24),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: KamrupaTheme.bgGray,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Text(
                                    "What's on your mind, ${widget.currentUser.displayName}?",
                                    style: const TextStyle(color: KamrupaTheme.textSecondary),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            TextButton.icon(
                              onPressed: () => _openComposer(preset: 'reel'),
                              icon: const Icon(Icons.videocam_rounded, color: Color(0xFFE1306C)),
                              label: const Text('Reel'),
                            ),
                            TextButton.icon(
                              onPressed: () => _openComposer(preset: 'image'),
                              icon: const Icon(Icons.photo_library_rounded, color: Color(0xFF45BD62)),
                              label: const Text('Photo/video'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          if (_posts.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('No posts here yet.')),
            );
          }

          final p = _posts[idx - headerCount];
          final isVid = (p.mediaType == 'video' || p.mediaType == 'reel') && p.mediaUrl != null;
          final cardKey = isVid ? _videoCardKeys.putIfAbsent(p.id, () => GlobalKey()) : null;
          return RepaintBoundary(
            key: ValueKey(p.id),
            child: Container(
              key: cardKey,
              child: PostCard(
                post: p,
                currentUser: widget.currentUser,
                onRefresh: _load,
                onOpenProfile: widget.onOpenProfile,
                autoPlayVideo: isVid && _visibleVideoPostId == p.id && widget.isActiveTab && !_fullScreenOpen,
                onOpenVideo: () async {
                  final videos = _posts
                      .where((e) => (e.mediaType == 'video' || e.mediaType == 'reel') && e.mediaUrl != null)
                      .toList();
                  final startIdx = videos.indexWhere((e) => e.id == p.id);
                  setState(() {
                    _fullScreenOpen = true;
                    _visibleVideoPostId = null;
                  });
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ReelsViewerScreen(
                        reels: videos,
                        initialIndex: startIdx < 0 ? 0 : startIdx,
                        currentUser: widget.currentUser,
                        onOpenProfile: widget.onOpenProfile,
                        onRefresh: _load,
                      ),
                    ),
                  );
                  if (mounted) {
                    setState(() => _fullScreenOpen = false);
                    _scheduleVisibilityCheck();
                  }
                },
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}
