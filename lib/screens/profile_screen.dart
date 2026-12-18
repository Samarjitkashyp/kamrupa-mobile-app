import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/avatar.dart';
import '../widgets/clean_video.dart';
import '../widgets/post_card.dart';
import 'friends_chat_screen.dart';

class ProfileScreen extends StatefulWidget {
  final int userId;
  final UserModel currentUser;
  final ValueChanged<UserModel> onUserUpdated;
  final ValueChanged<int> onOpenProfile;

  const ProfileScreen({
    super.key,
    required this.userId,
    required this.currentUser,
    required this.onUserUpdated,
    required this.onOpenProfile,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final _picker = ImagePicker();
  late TabController _tabCtrl;

  UserProfileModel? _profile;
  List<PostModel> _posts = [];
  List<UserBrief> _friends = [];
  bool _loading = true;
  bool _uploadingMedia = false;
  String? _error;

  bool get _isOwn => widget.userId == widget.currentUser.id;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 5, vsync: this);
    _load();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _load();
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_profile == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() => _error = null);
    }
    try {
      final results = await Future.wait([
        ApiClient.instance.getUserProfile(widget.userId),
        ApiClient.instance.getFeed(limit: 50),
        if (_isOwn) ApiClient.instance.getFriends() else Future.value(<UserBrief>[]),
      ]);
      if (!mounted) return;
      final prof = results[0] as UserProfileModel;
      final allPosts = results[1] as List<PostModel>;
      final friends = results[2] as List<UserBrief>;
      setState(() {
        _profile = prof;
        _posts = allPosts.where((p) => p.userId == widget.userId).toList();
        _friends = friends;
        _loading = false;
      });
      if (_isOwn) {
        widget.onUserUpdated(prof.user);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('ApiException: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _pickAndUpload({required bool isCover}) async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
    );
    if (file == null) return;
    setState(() => _uploadingMedia = true);
    try {
      final up = await ApiClient.instance.uploadFile('/posts/upload', file.path);
      final url = (up['url'] ?? '') as String;
      if (url.isNotEmpty) {
        final updated = await ApiClient.instance.updateMe(
          isCover ? {'cover_url': url} : {'avatar_url': url},
        );
        if (!mounted) return;
        widget.onUserUpdated(updated);
        await _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingMedia = false);
    }
  }

  Future<void> _removeMedia({required bool isCover}) async {
    setState(() => _uploadingMedia = true);
    try {
      final updated = isCover
          ? await ApiClient.instance.deleteMyCover()
          : await ApiClient.instance.deleteMyAvatar();
      if (!mounted) return;
      widget.onUserUpdated(updated);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingMedia = false);
    }
  }

  void _showMediaOptions({required bool isCover, required bool hasExisting}) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: KamrupaTheme.fbBlue),
              title: Text(isCover ? 'Upload cover photo' : 'Upload profile photo'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUpload(isCover: isCover);
              },
            ),
            if (hasExisting)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: KamrupaTheme.dangerRed),
                title: Text(
                  isCover ? 'Remove cover photo' : 'Remove profile photo',
                  style: const TextStyle(color: KamrupaTheme.dangerRed),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _removeMedia(isCover: isCover);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleFriendAction(String status) async {
    try {
      if (status == 'none') {
        await ApiClient.instance.sendFriendRequest(widget.userId);
      } else if (status == 'pending_received') {
        await ApiClient.instance.acceptFriendRequest(widget.userId);
      } else if (status == 'friends') {
        await ApiClient.instance.unfriend(widget.userId);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    }
  }

  void _openEditProfile(UserModel user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _EditProfileSheet(
        user: user,
        onSaved: (updated) {
          widget.onUserUpdated(updated);
          _load();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || _profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Could not load profile'),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final prof = _profile!;
    final user = prof.user;
    final coverResolved = ApiClient.instance.resolveMediaUrl(user.coverUrl);
    final reels = _posts
        .where((p) => (p.mediaType == 'video' || p.mediaType == 'reel') && p.mediaUrl != null)
        .toList();

    return Scaffold(
      appBar: Navigator.canPop(context)
          ? AppBar(title: Text(user.displayName))
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Container(
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Cover photo
                        GestureDetector(
                          onTap: _isOwn
                              ? () => _showMediaOptions(
                                    isCover: true,
                                    hasExisting: coverResolved.isNotEmpty,
                                  )
                              : null,
                          child: Container(
                            height: 200,
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              gradient: KamrupaTheme.brandGradient,
                            ),
                            child: coverResolved.isNotEmpty
                                ? Image.network(
                                    coverResolved,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                  )
                                : const Center(
                                    child: Icon(
                                      Icons.landscape_outlined,
                                      size: 48,
                                      color: Colors.white54,
                                    ),
                                  ),
                          ),
                        ),
                        if (_isOwn)
                          Positioned(
                            right: 12,
                            bottom: 12,
                            child: Material(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => _showMediaOptions(
                                  isCover: true,
                                  hasExisting: coverResolved.isNotEmpty,
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.camera_alt_outlined, color: Colors.white, size: 16),
                                      SizedBox(width: 6),
                                      Text(
                                        'Edit cover',
                                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        // Avatar
                        Positioned(
                          left: 16,
                          bottom: -48,
                          child: GestureDetector(
                            onTap: _isOwn
                                ? () => _showMediaOptions(
                                      isCover: false,
                                      hasExisting: (user.avatarUrl ?? '').isNotEmpty,
                                    )
                                : null,
                            child: Stack(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: UserAvatar(
                                    url: user.avatarUrl,
                                    name: user.displayName,
                                    radius: 50,
                                  ),
                                ),
                                if (_isOwn)
                                  Positioned(
                                    right: 2,
                                    bottom: 2,
                                    child: CircleAvatar(
                                      radius: 16,
                                      backgroundColor: KamrupaTheme.bgGray,
                                      child: const Icon(
                                        Icons.camera_alt,
                                        size: 16,
                                        color: KamrupaTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_uploadingMedia)
                      const Padding(
                        padding: EdgeInsets.only(top: 52),
                        child: LinearProgressIndicator(minHeight: 2),
                      )
                    else
                      const SizedBox(height: 56),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: KamrupaTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '@${user.username}',
                            style: const TextStyle(color: KamrupaTheme.textSecondary),
                          ),
                          if ((user.bio ?? '').isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(user.bio!),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _statBadge('${prof.postsCount}', 'Posts'),
                              const SizedBox(width: 16),
                              _statBadge('${prof.followersCount}', 'Followers'),
                              const SizedBox(width: 16),
                              _statBadge('${prof.followingCount}', 'Following'),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              if (_isOwn)
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () => _openEditProfile(user),
                                    icon: const Icon(Icons.edit_outlined, size: 18),
                                    label: const Text('Edit profile'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: KamrupaTheme.fbBlue,
                                    ),
                                  ),
                                )
                              else ...[
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: prof.friendshipStatus == 'pending_sent'
                                        ? null
                                        : () => _handleFriendAction(prof.friendshipStatus),
                                    icon: Icon(
                                      prof.friendshipStatus == 'friends'
                                          ? Icons.how_to_reg
                                          : prof.friendshipStatus == 'pending_sent'
                                              ? Icons.schedule
                                              : Icons.person_add_outlined,
                                      size: 18,
                                    ),
                                    label: Text(switch (prof.friendshipStatus) {
                                      'friends' => 'Friends',
                                      'pending_sent' => 'Request Sent',
                                      'pending_received' => 'Accept Request',
                                      _ => 'Add Friend',
                                    }),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: KamrupaTheme.fbBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                OutlinedButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChatScreen(
                                        currentUser: widget.currentUser,
                                        peerId: user.id,
                                        peerName: user.displayName,
                                        peerAvatarUrl: user.avatarUrl,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                                  label: const Text('Message'),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TabBar(
                      controller: _tabCtrl,
                      isScrollable: true,
                      labelColor: KamrupaTheme.fbBlue,
                      unselectedLabelColor: KamrupaTheme.textSecondary,
                      indicatorColor: KamrupaTheme.fbBlue,
                      tabs: const [
                        Tab(text: 'Posts'),
                        Tab(text: 'About'),
                        Tab(text: 'Friends'),
                        Tab(text: 'Photos'),
                        Tab(text: 'Reels'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabCtrl,
            children: [
              // Posts
              _posts.isEmpty
                  ? const Center(child: Text('No posts yet'))
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 10, bottom: 32),
                      itemCount: _posts.length,
                      itemBuilder: (_, i) => PostCard(
                        post: _posts[i],
                        currentUser: widget.currentUser,
                        onRefresh: _load,
                        onOpenProfile: widget.onOpenProfile,
                      ),
                    ),
              // About
              _AboutTab(user: user),
              // Friends
              _isOwn
                  ? (_friends.isEmpty
                      ? const Center(child: Text('No friends yet'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _friends.length,
                          itemBuilder: (_, i) {
                            final f = _friends[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: UserAvatar(
                                  url: f.avatarUrl,
                                  name: f.displayName,
                                ),
                                title: Text(f.displayName),
                                subtitle: Text('@${f.username}'),
                                onTap: () => widget.onOpenProfile(f.id),
                              ),
                            );
                          },
                        ))
                  : const Center(child: Text('Friends list is private')),
              // Photos
              prof.photos.isEmpty
                  ? const Center(child: Text('No photos yet'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(8),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 6,
                        mainAxisSpacing: 6,
                      ),
                      itemCount: prof.photos.length,
                      itemBuilder: (_, i) => ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          ApiClient.instance.resolveMediaUrl(prof.photos[i]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
              // Reels
              reels.isEmpty
                  ? const Center(child: Text('No reels yet'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: reels.length,
                      itemBuilder: (_, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: CleanVideoPlayer(
                          url: ApiClient.instance.resolveMediaUrl(reels[i].mediaUrl),
                          aspectRatio: 9 / 14,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statBadge(String count, String label) {
    return Row(
      children: [
        Text(
          count,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(color: KamrupaTheme.textSecondary, fontSize: 13),
        ),
      ],
    );
  }
}

class _AboutTab extends StatelessWidget {
  final UserModel user;
  const _AboutTab({required this.user});

  @override
  Widget build(BuildContext context) {
    final rows = <(IconData, String, String?)>[
      (Icons.work_outline, 'Work', user.work),
      (Icons.school_outlined, 'Education', user.education),
      (Icons.location_on_outlined, 'Location', user.location),
      (Icons.home_outlined, 'Hometown', user.hometown),
      (Icons.location_city_outlined, 'City / State', [user.city, user.state, user.country].where((e) => (e ?? '').isNotEmpty).join(', ')),
      (Icons.flag_outlined, 'Nationality', user.nationality),
      (Icons.person_outline, 'Gender', user.gender),
      (Icons.phone_outlined, 'Mobile', user.mobileNumber),
      (Icons.markunread_mailbox_outlined, 'Postal Code', user.postalCode),
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Details',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 10),
                for (final (icon, label, val) in rows)
                  if (val != null && val.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Icon(icon, size: 20, color: KamrupaTheme.textSecondary),
                          const SizedBox(width: 12),
                          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
                          Expanded(child: Text(val)),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  final UserModel user;
  final ValueChanged<UserModel> onSaved;
  const _EditProfileSheet({required this.user, required this.onSaved});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _picker = ImagePicker();
  final _bioFocus = FocusNode();

  late UserModel _user;
  late final TextEditingController _fullName;
  late final TextEditingController _bio;
  late final TextEditingController _work;
  late final TextEditingController _education;
  late final TextEditingController _location;
  late final TextEditingController _hometown;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _country;
  late final TextEditingController _mobile;
  late final TextEditingController _postal;

  bool _saving = false;
  bool _uploadingAvatar = false;
  bool _uploadingCover = false;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _fullName = TextEditingController(text: _user.fullName ?? '');
    _bio = TextEditingController(text: _user.bio ?? '');
    _work = TextEditingController(text: _user.work ?? '');
    _education = TextEditingController(text: _user.education ?? '');
    _location = TextEditingController(text: _user.location ?? '');
    _hometown = TextEditingController(text: _user.hometown ?? '');
    _city = TextEditingController(text: _user.city ?? '');
    _state = TextEditingController(text: _user.state ?? '');
    _country = TextEditingController(text: _user.country ?? '');
    _mobile = TextEditingController(text: _user.mobileNumber ?? '');
    _postal = TextEditingController(text: _user.postalCode ?? '');
  }

  @override
  void dispose() {
    _bioFocus.dispose();
    _fullName.dispose();
    _bio.dispose();
    _work.dispose();
    _education.dispose();
    _location.dispose();
    _hometown.dispose();
    _city.dispose();
    _state.dispose();
    _country.dispose();
    _mobile.dispose();
    _postal.dispose();
    super.dispose();
  }

  void _setMediaBusy({required bool isCover, required bool busy}) {
    if (!mounted) return;
    setState(() {
      if (isCover) {
        _uploadingCover = busy;
      } else {
        _uploadingAvatar = busy;
      }
    });
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString().replaceFirst('ApiException: ', '')),
      ),
    );
  }

  Future<void> _pickAndUploadMedia({required bool isCover}) async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
    );
    if (file == null) return;
    _setMediaBusy(isCover: isCover, busy: true);
    try {
      final up = await ApiClient.instance.uploadFile('/posts/upload', file.path);
      final url = (up['url'] ?? '') as String;
      if (url.isNotEmpty) {
        final updated = await ApiClient.instance.updateMe(
          isCover ? {'cover_url': url} : {'avatar_url': url},
        );
        if (!mounted) return;
        setState(() => _user = updated);
        widget.onSaved(updated);
      }
    } catch (e) {
      _showError(e);
    } finally {
      _setMediaBusy(isCover: isCover, busy: false);
    }
  }

  Future<void> _removeMedia({required bool isCover}) async {
    _setMediaBusy(isCover: isCover, busy: true);
    try {
      final updated = isCover
          ? await ApiClient.instance.deleteMyCover()
          : await ApiClient.instance.deleteMyAvatar();
      if (!mounted) return;
      setState(() => _user = updated);
      widget.onSaved(updated);
    } catch (e) {
      _showError(e);
    } finally {
      _setMediaBusy(isCover: isCover, busy: false);
    }
  }

  void _showMediaOptions({required bool isCover}) {
    final existingUrl = isCover ? _user.coverUrl : _user.avatarUrl;
    final hasExisting = existingUrl != null && existingUrl.isNotEmpty;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: KamrupaTheme.borderGray,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: KamrupaTheme.fbBlue),
              title: Text(isCover ? 'Upload cover photo' : 'Upload profile photo'),
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickAndUploadMedia(isCover: isCover);
              },
            ),
            if (hasExisting)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: KamrupaTheme.dangerRed),
                title: Text(
                  isCover ? 'Remove cover photo' : 'Remove profile photo',
                  style: const TextStyle(color: KamrupaTheme.dangerRed),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _removeMedia(isCover: isCover);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final updated = await ApiClient.instance.updateMe({
        'full_name': _fullName.text.trim(),
        'bio': _bio.text.trim(),
        'work': _work.text.trim(),
        'education': _education.text.trim(),
        'location': _location.text.trim(),
        'hometown': _hometown.text.trim(),
        'city': _city.text.trim(),
        'state': _state.text.trim(),
        'country': _country.text.trim(),
        'mobile_number': _mobile.text.trim(),
        'postal_code': _postal.text.trim(),
      });
      if (!mounted) return;
      widget.onSaved(updated);
      Navigator.pop(context);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final coverResolved = ApiClient.instance.resolveMediaUrl(_user.coverUrl);
    final bioHasText = _bio.text.trim().isNotEmpty;

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.90,
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: KamrupaTheme.borderGray,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: KamrupaTheme.textPrimary),
                    onPressed: _saving ? null : () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      'Edit profile',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: KamrupaTheme.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: KamrupaTheme.fbBlue,
                            ),
                          )
                        : const Text(
                            'Save',
                            style: TextStyle(
                              color: KamrupaTheme.fbBlue,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: KamrupaTheme.borderGray),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _sectionHeader(
                      'Profile picture',
                      actionLabel: 'Edit',
                      onAction: _uploadingAvatar
                          ? null
                          : () => _showMediaOptions(isCover: false),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: GestureDetector(
                        onTap: _uploadingAvatar
                            ? null
                            : () => _showMediaOptions(isCover: false),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            UserAvatar(
                              url: _user.avatarUrl,
                              name: _user.displayName,
                              radius: 48,
                            ),
                            if (_uploadingAvatar)
                              Container(
                                width: 96,
                                height: 96,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.black38,
                                ),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, thickness: 1, color: KamrupaTheme.borderGray),
                    const SizedBox(height: 16),
                    _sectionHeader(
                      'Cover photo',
                      actionLabel: 'Edit',
                      onAction: _uploadingCover
                          ? null
                          : () => _showMediaOptions(isCover: true),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _uploadingCover
                          ? null
                          : () => _showMediaOptions(isCover: true),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          height: 140,
                          width: double.infinity,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (coverResolved.isNotEmpty)
                                Image.network(
                                  coverResolved,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    decoration: const BoxDecoration(
                                      gradient: KamrupaTheme.brandGradient,
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  decoration: const BoxDecoration(
                                    gradient: KamrupaTheme.brandGradient,
                                  ),
                                ),
                              if (_uploadingCover)
                                Container(
                                  color: Colors.black38,
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, thickness: 1, color: KamrupaTheme.borderGray),
                    const SizedBox(height: 16),
                    _sectionHeader(
                      'Bio',
                      actionLabel: bioHasText ? 'Edit' : 'Add',
                      onAction: () => _bioFocus.requestFocus(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _bio,
                      focusNode: _bioFocus,
                      minLines: 3,
                      maxLines: 5,
                      onChanged: (_) => setState(() {}),
                      decoration: _fbInputDecoration('Describe yourself...'),
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, thickness: 1, color: KamrupaTheme.borderGray),
                    const SizedBox(height: 16),
                    _sectionHeader('Details'),
                    const SizedBox(height: 12),
                    _detailRow(Icons.person_outline, _fullName, 'Full Name'),
                    _detailRow(Icons.work_outline, _work, 'Work'),
                    _detailRow(Icons.school_outlined, _education, 'Education'),
                    _detailRow(Icons.location_on_outlined, _location, 'Current Location'),
                    _detailRow(Icons.home_outlined, _hometown, 'Hometown'),
                    _detailRow(Icons.location_city_outlined, _city, 'City'),
                    _detailRow(Icons.map_outlined, _state, 'State'),
                    _detailRow(Icons.public_outlined, _country, 'Country'),
                    _detailRow(
                      Icons.phone_outlined,
                      _mobile,
                      'Mobile Number',
                      keyboardType: TextInputType.phone,
                    ),
                    _detailRow(
                      Icons.markunread_mailbox_outlined,
                      _postal,
                      'Postal Code',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: FilledButton(
                          onPressed: _saving ? null : _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: KamrupaTheme.fbBlue,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Save changes',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(
    String title, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: KamrupaTheme.textPrimary,
          ),
        ),
        const Spacer(),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(
                color: KamrupaTheme.fbBlue,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  InputDecoration _fbInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: KamrupaTheme.textSecondary),
      filled: true,
      fillColor: KamrupaTheme.bgGray,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: KamrupaTheme.fbBlue, width: 1.5),
      ),
    );
  }

  Widget _detailRow(
    IconData icon,
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: KamrupaTheme.textSecondary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              decoration: _fbInputDecoration(label),
            ),
          ),
        ],
      ),
    );
  }
}
