import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import 'avatar.dart';
import 'clean_video.dart';

const Map<String, Map<String, dynamic>> kReactions = {
  'like': {'label': 'Like', 'emoji': '👍', 'color': Color(0xFF1877F2)},
  'love': {'label': 'Love', 'emoji': '❤️', 'color': Color(0xFFF33E58)},
  'haha': {'label': 'Haha', 'emoji': '😆', 'color': Color(0xFFF7B125)},
  'wow': {'label': 'Wow', 'emoji': '😮', 'color': Color(0xFFF7B125)},
  'sad': {'label': 'Sad', 'emoji': '😢', 'color': Color(0xFFF7B125)},
  'angry': {'label': 'Angry', 'emoji': '😡', 'color': Color(0xFFE9710F)},
};

class PostCard extends StatefulWidget {
  final PostModel post;
  final UserModel currentUser;
  final VoidCallback onRefresh;
  final ValueChanged<int> onOpenProfile;
  final VoidCallback? onOpenVideo;
  final bool autoPlayVideo;

  const PostCard({
    super.key,
    required this.post,
    required this.currentUser,
    required this.onRefresh,
    required this.onOpenProfile,
    this.onOpenVideo,
    this.autoPlayVideo = false,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final _likeKey = GlobalKey();
  OverlayEntry? _reactionOverlay;
  String? _myReaction;
  late int _reactionsCount;
  late int _commentsCount;
  late bool _isSaved;
  int _reactAnimTick = 0;

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
  }

  @override
  void dispose() {
    _removeReactionOverlay();
    super.dispose();
  }

  void _removeReactionOverlay() {
    _reactionOverlay?.remove();
    _reactionOverlay = null;
  }

  @override
  void didUpdateWidget(covariant PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post != widget.post) {
      _syncFromWidget();
    }
  }

  void _syncFromWidget() {
    _myReaction = widget.post.myReaction;
    _reactionsCount = widget.post.reactionsCount;
    _commentsCount = widget.post.commentsCount;
    _isSaved = widget.post.isSaved;
  }

  bool get _isOwner => widget.post.userId == widget.currentUser.id;

  Future<void> _react(BuildContext context, String type) async {
    _removeReactionOverlay();
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.mediumImpact();

    final prevReaction = _myReaction;
    final prevCount = _reactionsCount;

    setState(() {
      _reactAnimTick++;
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _myReaction = prevReaction;
        _reactionsCount = prevCount;
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _showReactionPicker(BuildContext context) {
    _removeReactionOverlay();
    HapticFeedback.selectionClick();
    final box = _likeKey.currentContext?.findRenderObject() as RenderBox?;
    final overlayBox = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlayBox == null) return;

    final pos = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    final top = (pos.dy - 62).clamp(60.0, overlayBox.size.height - 120);
    final left = pos.dx.clamp(12.0, (overlayBox.size.width - 310).clamp(12.0, overlayBox.size.width));

    _reactionOverlay = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _removeReactionOverlay,
            ),
          ),
          Positioned(
            left: left,
            top: top,
            child: Material(
              color: Colors.transparent,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.75, end: 1.0),
                duration: const Duration(milliseconds: 220),
                curve: Curves.elasticOut,
                builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(color: KamrupaTheme.borderGray),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var idx = 0; idx < kReactions.entries.length; idx++)
                        _ReactionTrayItem(
                          emoji: kReactions.entries.elementAt(idx).value['emoji'] as String,
                          delayMs: idx * 25,
                          onTap: () => _react(context, kReactions.entries.elementAt(idx).key),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    Overlay.of(context).insert(_reactionOverlay!);
  }

  void _showMoreMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(_isSaved ? Icons.bookmark : Icons.bookmark_border, color: KamrupaTheme.fbBlue),
              title: Text(_isSaved ? 'Unsave post' : 'Save post'),
              onTap: () async {
                Navigator.pop(ctx);
                final prev = _isSaved;
                setState(() => _isSaved = !prev);
                try {
                  final saved = await ApiClient.instance.toggleSavePost(widget.post.id);
                  if (mounted) setState(() => _isSaved = saved);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(saved ? 'Saved to your items' : 'Removed from saved')),
                    );
                  }
                } catch (e) {
                  if (mounted) setState(() => _isSaved = prev);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share post'),
              onTap: () {
                Navigator.pop(ctx);
                _showShareDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Copy link'),
              onTap: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: '${ApiClient.instance.baseUrl}/?post=${widget.post.id}'));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied')));
              },
            ),
            if (_isOwner)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: KamrupaTheme.dangerRed),
                title: const Text('Delete post', style: TextStyle(color: KamrupaTheme.dangerRed)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ApiClient.instance.deletePost(widget.post.id);
                  widget.onRefresh();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showShareDialog(BuildContext context) {
    final capCtrl = TextEditingController();
    String vis = 'public';
    bool sharing = false;
    final origPost = widget.post.sharedPost ?? widget.post;
    final origAuthor = origPost.author?.displayName ?? 'User #${origPost.userId}';
    final origThumb = origPost.mediaType == 'image'
        ? ApiClient.instance.resolveMediaUrl(origPost.mediaUrl)
        : '';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 10,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: KamrupaTheme.borderGray,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text(
                        'Share post',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  // User + Audience Pill
                  Row(
                    children: [
                      UserAvatar(
                        url: widget.currentUser.avatarUrl,
                        name: widget.currentUser.displayName,
                        radius: 22,
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.currentUser.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: KamrupaTheme.bgGray,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: vis,
                                isDense: true,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: KamrupaTheme.textPrimary,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'public',
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.public, size: 14),
                                        SizedBox(width: 4),
                                        Text('Public'),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'friends',
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.group_outlined, size: 14),
                                        SizedBox(width: 4),
                                        Text('Friends'),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'only_me',
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.lock_outline, size: 14),
                                        SizedBox(width: 4),
                                        Text('Only me'),
                                      ],
                                    ),
                                  ),
                                ],
                                onChanged: (v) => setModalState(() => vis = v ?? 'public'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: capCtrl,
                    maxLines: 3,
                    minLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Say something about this...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Embedded Original Post Preview
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: KamrupaTheme.bgGray.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: KamrupaTheme.borderGray),
                    ),
                    child: Row(
                      children: [
                        if (origThumb.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              origThumb,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox.shrink(),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ] else if (origPost.mediaType == 'video' || origPost.mediaType == 'reel') ...[
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                origAuthor,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              if ((origPost.caption ?? '').isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    origPost.caption!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: KamrupaTheme.textSecondary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: sharing
                        ? null
                        : () async {
                            setModalState(() => sharing = true);
                            SystemSound.play(SystemSoundType.click);
                            HapticFeedback.mediumImpact();
                            try {
                              await ApiClient.instance.sharePost(
                                widget.post.id,
                                caption: capCtrl.text.trim().isEmpty ? null : capCtrl.text.trim(),
                                visibility: vis,
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Shared to your feed!')),
                                );
                              }
                              widget.onRefresh();
                            } catch (e) {
                              setModalState(() => sharing = false);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())),
                                );
                              }
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: KamrupaTheme.fbBlue,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      sharing ? 'Sharing...' : 'Share now',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _quickShareAction(
                        icon: Icons.link_rounded,
                        label: 'Copy link',
                        onTap: () {
                          Navigator.pop(ctx);
                          Clipboard.setData(
                            ClipboardData(text: '${ApiClient.instance.baseUrl}/?post=${widget.post.id}'),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Link copied')),
                          );
                        },
                      ),
                      _quickShareAction(
                        icon: _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        label: _isSaved ? 'Saved' : 'Save post',
                        onTap: () async {
                          Navigator.pop(ctx);
                          final saved = await ApiClient.instance.toggleSavePost(widget.post.id);
                          if (mounted) setState(() => _isSaved = saved);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(saved ? 'Saved to your items' : 'Removed from saved')),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickShareAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: KamrupaTheme.bgGray,
            child: Icon(icon, color: KamrupaTheme.textPrimary, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  void _openCommentsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => PostCommentsSheet(
        postId: widget.post.id,
        currentUser: widget.currentUser,
        reactionsCount: _reactionsCount,
        onAdded: () {
          if (mounted) setState(() => _commentsCount++);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final author = post.author;
    final authorName = author?.displayName ?? 'User #${post.userId}';
    final myRx = _myReaction != null ? kReactions[_myReaction] : null;
    final isVideo = post.mediaType == 'video' || post.mediaType == 'reel';
    final mediaUrl = ApiClient.instance.resolveMediaUrl(post.mediaUrl);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 6, 8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => widget.onOpenProfile(post.userId),
                  child: UserAvatar(url: author?.avatarUrl, name: authorName, radius: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => widget.onOpenProfile(post.userId),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authorName,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        Row(
                          children: [
                            Text(
                              post.visibility.replaceAll('_', ' '),
                              style: const TextStyle(fontSize: 12, color: KamrupaTheme.textSecondary),
                            ),
                            if (post.mediaType == 'reel')
                              const Text(
                                ' · Reel',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFE1306C)),
                              ),
                            if (post.pageName != null)
                              Text(' · ${post.pageName}', style: const TextStyle(fontSize: 12, color: KamrupaTheme.fbBlue)),
                            if (post.groupName != null)
                              Text(' · ${post.groupName}', style: const TextStyle(fontSize: 12, color: KamrupaTheme.fbBlue)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.more_horiz, color: KamrupaTheme.textSecondary),
                  onPressed: () => _showMoreMenu(context),
                ),
              ],
            ),
          ),
          if (post.caption != null && post.caption!.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Text(post.caption!, style: const TextStyle(fontSize: 15, height: 1.35)),
            ),
          if (mediaUrl.isNotEmpty)
            isVideo
                ? CleanVideoPlayer(
                    url: mediaUrl,
                    autoPlay: widget.autoPlayVideo,
                    onOpenFullScreen: widget.onOpenVideo,
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: Image.network(
                      mediaUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
          if (post.sharedPost != null)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(color: KamrupaTheme.borderGray),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.sharedPost!.author?.displayName ?? 'Original Post',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  if (post.sharedPost!.caption != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(post.sharedPost!.caption!, style: const TextStyle(fontSize: 13)),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    if (_reactionsCount > 0) ...[
                      Text(
                        _myReaction != null
                            ? '${kReactions[_myReaction]!['emoji']} '
                            : '👍❤️ ',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                    Text(
                      _reactionsCount == 0 ? 'Be the first to react' : '$_reactionsCount',
                      style: const TextStyle(fontSize: 12.5, color: KamrupaTheme.textSecondary),
                    ),
                  ],
                ),
                Text(
                  '$_commentsCount comments · ${post.sharesCount} shares',
                  style: const TextStyle(fontSize: 12.5, color: KamrupaTheme.textSecondary),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: KamrupaTheme.borderGray),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  key: _likeKey,
                  onTap: () => _react(context, _myReaction ?? 'like'),
                  onLongPress: () => _showReactionPicker(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(_reactAnimTick),
                      tween: Tween(begin: _reactAnimTick == 0 ? 1.0 : 1.35, end: 1.0),
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.elasticOut,
                      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (myRx != null)
                            Text(myRx['emoji'] as String, style: const TextStyle(fontSize: 18))
                          else
                            const Icon(
                              Icons.thumb_up_outlined,
                              size: 19,
                              color: KamrupaTheme.textSecondary,
                            ),
                          const SizedBox(width: 6),
                          Text(
                            (myRx?['label'] as String?) ?? 'Like',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: (myRx?['color'] as Color?) ?? KamrupaTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => _openCommentsSheet(context),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline, size: 18, color: KamrupaTheme.textSecondary),
                        SizedBox(width: 6),
                        Text('Comment', style: TextStyle(fontWeight: FontWeight.w600, color: KamrupaTheme.textSecondary)),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => _showShareDialog(context),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.share_outlined, size: 18, color: KamrupaTheme.textSecondary),
                        SizedBox(width: 6),
                        Text('Share', style: TextStyle(fontWeight: FontWeight.w600, color: KamrupaTheme.textSecondary)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReactionTrayItem extends StatefulWidget {
  final String emoji;
  final int delayMs;
  final VoidCallback onTap;

  const _ReactionTrayItem({
    required this.emoji,
    required this.delayMs,
    required this.onTap,
  });

  @override
  State<_ReactionTrayItem> createState() => _ReactionTrayItemState();
}

class _ReactionTrayItemState extends State<_ReactionTrayItem> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _visible ? 1.0 : 0.2,
      duration: const Duration(milliseconds: 220),
      curve: Curves.elasticOut,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Text(widget.emoji, style: const TextStyle(fontSize: 28)),
        ),
      ),
    );
  }
}

class PostCommentsSheet extends StatefulWidget {
  final int postId;
  final UserModel currentUser;
  final int reactionsCount;
  final VoidCallback onAdded;

  const PostCommentsSheet({
    super.key,
    required this.postId,
    required this.currentUser,
    required this.reactionsCount,
    required this.onAdded,
  });

  @override
  State<PostCommentsSheet> createState() => _PostCommentsSheetState();
}

class _PostCommentsSheetState extends State<PostCommentsSheet> {
  List<CommentModel> _comments = [];
  bool _loading = true;
  bool _showEmojiPicker = false;
  int? _replyParentId;
  String? _replyTargetLabel;
  final _ctrl = TextEditingController();
  final _focusNode = FocusNode();

  static const _quickEmojis = ['❤️', '🙌', '🔥', '👏', '😢', '😍', '😮', '😂', '👍', '🎉'];
  static const _allEmojis = [
    '😀', '😂', '🥰', '😍', '🤩', '😘', '😎', '🥳',
    '😢', '😭', '😡', '🤯', '👍', '👎', '👏', '🙌',
    '🙏', '🔥', '❤️', '💔', '💯', '✨', '🎉', '💐',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await ApiClient.instance.getComments(widget.postId);
      if (mounted) setState(() => _comments = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _insertEmoji(String emoji) {
    final text = _ctrl.text;
    final sel = _ctrl.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final updated = text.replaceRange(start, end, emoji);
    _ctrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
    HapticFeedback.selectionClick();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final parentId = _replyParentId;
    _ctrl.clear();
    setState(() {
      _replyParentId = null;
      _replyTargetLabel = null;
    });
    SystemSound.play(SystemSoundType.click);
    await ApiClient.instance.addComment(widget.postId, text, parentId: parentId);
    widget.onAdded();
    await _load();
  }

  Widget _buildCommentTile(CommentModel c, {bool isReply = false}) {
    return Padding(
      padding: EdgeInsets.only(left: isReply ? 40 : 0, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(name: 'U${c.userId}', radius: isReply ? 14 : 17),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: KamrupaTheme.bgGray,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'User #${c.userId}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(c.text, style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 10, top: 4),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _replyParentId = isReply ? c.parentId : c.id;
                            _replyTargetLabel = 'User #${c.userId}';
                          });
                          _focusNode.requestFocus();
                        },
                        child: const Text(
                          'Reply',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: KamrupaTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (c.replies.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final r in c.replies) _buildCommentTile(r, isReply: true),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: KamrupaTheme.borderGray,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    if (widget.reactionsCount > 0)
                      Text(
                        '👍❤️ ${widget.reactionsCount}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    const Spacer(),
                    const Text('Comments', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _comments.isEmpty
                        ? const Center(
                            child: Text(
                              'No comments yet. Be the first to comment!',
                              style: TextStyle(color: KamrupaTheme.textSecondary),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                            itemCount: _comments.length,
                            itemBuilder: (_, i) => _buildCommentTile(_comments[i]),
                          ),
              ),
              if (_replyTargetLabel != null)
                Container(
                  color: KamrupaTheme.bgGray,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Row(
                    children: [
                      Text(
                        'Replying to $_replyTargetLabel',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => setState(() {
                          _replyParentId = null;
                          _replyTargetLabel = null;
                        }),
                        child: const Icon(Icons.close, size: 16),
                      ),
                    ],
                  ),
                ),
              // Quick Facebook-style emoji strip
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: KamrupaTheme.borderGray, width: 0.7)),
                ),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: SizedBox(
                  height: 30,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: _quickEmojis.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _insertEmoji(_quickEmojis[i]),
                      child: Text(_quickEmojis[i], style: const TextStyle(fontSize: 22)),
                    ),
                  ),
                ),
              ),
              // Comment composer
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: Row(
                  children: [
                    UserAvatar(
                      url: widget.currentUser.avatarUrl,
                      name: widget.currentUser.displayName,
                      radius: 17,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: KamrupaTheme.bgGray,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _ctrl,
                                focusNode: _focusNode,
                                onTap: () {
                                  if (_showEmojiPicker) setState(() => _showEmojiPicker = false);
                                },
                                onSubmitted: (_) => _send(),
                                decoration: const InputDecoration(
                                  hintText: 'Write a comment...',
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                if (!_showEmojiPicker) _focusNode.unfocus();
                                setState(() => _showEmojiPicker = !_showEmojiPicker);
                              },
                              icon: Icon(
                                _showEmojiPicker
                                    ? Icons.keyboard_outlined
                                    : Icons.emoji_emotions_outlined,
                                color: KamrupaTheme.textSecondary,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: _send,
                      icon: const Icon(Icons.send_rounded, color: KamrupaTheme.fbBlue),
                    ),
                  ],
                ),
              ),
              if (_showEmojiPicker)
                Container(
                  height: 160,
                  color: KamrupaTheme.bgGray,
                  padding: const EdgeInsets.all(10),
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 8,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                    ),
                    itemCount: _allEmojis.length,
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _insertEmoji(_allEmojis[i]),
                      child: Center(
                        child: Text(_allEmojis[i], style: const TextStyle(fontSize: 24)),
                      ),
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
