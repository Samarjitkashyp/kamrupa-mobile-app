import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/avatar.dart';
import '../widgets/post_card.dart';

enum _GroupFilter { discover, joined, yours }

class CommunitiesScreen extends StatefulWidget {
  final UserModel currentUser;
  final ValueChanged<int> onOpenProfile;

  const CommunitiesScreen({
    super.key,
    required this.currentUser,
    required this.onOpenProfile,
  });

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  _GroupFilter _groupFilter = _GroupFilter.discover;
  List<PageModel> _pages = [];
  List<GroupModel> _groups = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_pages.isEmpty && _groups.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      final res = await Future.wait([
        ApiClient.instance.getPages(),
        ApiClient.instance.getGroups(),
      ]);
      if (!mounted) return;
      setState(() {
        _pages = res[0] as List<PageModel>;
        _groups = res[1] as List<GroupModel>;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<GroupModel> get _filteredGroups {
    return _groups.where((g) {
      return switch (_groupFilter) {
        _GroupFilter.discover => true,
        _GroupFilter.joined => g.isMember,
        _GroupFilter.yours => g.ownerId == widget.currentUser.id,
      };
    }).toList();
  }

  void _openCreatePage() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CreatePageSheet(onCreated: _load),
    );
  }

  void _openCreateGroup() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CreateGroupWizard(onCreated: _load),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabCtrl,
            labelColor: KamrupaTheme.fbBlue,
            unselectedLabelColor: KamrupaTheme.textSecondary,
            indicatorColor: KamrupaTheme.fbBlue,
            tabs: const [
              Tab(icon: Icon(Icons.groups_outlined), text: 'Groups'),
              Tab(icon: Icon(Icons.flag_outlined), text: 'Pages'),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _buildGroupsTab(),
                    // Pages
                    RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          FilledButton.icon(
                            onPressed: _openCreatePage,
                            icon: const Icon(Icons.add),
                            label: const Text('Create New Page'),
                            style: FilledButton.styleFrom(
                              backgroundColor: KamrupaTheme.fbBlue,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_pages.isEmpty)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(32),
                                child: Text('No pages yet.'),
                              ),
                            )
                          else
                            for (final p in _pages) _pageCard(p),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildGroupsTab() {
    final items = _filteredGroups;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterPill(
                  label: 'Discover',
                  icon: Icons.explore_outlined,
                  selected: _groupFilter == _GroupFilter.discover,
                  onTap: () => setState(() => _groupFilter = _GroupFilter.discover),
                ),
                const SizedBox(width: 8),
                _filterPill(
                  label: 'Joined',
                  icon: Icons.check_circle_outline,
                  selected: _groupFilter == _GroupFilter.joined,
                  onTap: () => setState(() => _groupFilter = _GroupFilter.joined),
                ),
                const SizedBox(width: 8),
                _filterPill(
                  label: 'Your groups',
                  icon: Icons.admin_panel_settings_outlined,
                  selected: _groupFilter == _GroupFilter.yours,
                  onTap: () => setState(() => _groupFilter = _GroupFilter.yours),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  onPressed: _openCreateGroup,
                  avatar: const Icon(Icons.add, size: 18, color: KamrupaTheme.fbBlue),
                  label: const Text(
                    '+ Create',
                    style: TextStyle(
                      color: KamrupaTheme.fbBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  backgroundColor: KamrupaTheme.fbBlue.withValues(alpha: 0.1),
                  side: BorderSide(color: KamrupaTheme.fbBlue.withValues(alpha: 0.3)),
                  shape: const StadiumBorder(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: KamrupaTheme.borderGray),
              ),
              child: Column(
                children: [
                  const Icon(Icons.groups_outlined, size: 48, color: KamrupaTheme.textSecondary),
                  const SizedBox(height: 10),
                  Text(
                    _groupFilter == _GroupFilter.joined
                        ? 'You have not joined any groups yet.'
                        : _groupFilter == _GroupFilter.yours
                            ? 'You have not created any groups yet.'
                            : 'No groups yet. Create the first one!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: KamrupaTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final g in items) _groupCard(g),
        ],
      ),
    );
  }

  Widget _filterPill({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      avatar: Icon(
        icon,
        size: 17,
        color: selected ? Colors.white : KamrupaTheme.textPrimary,
      ),
      label: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : KamrupaTheme.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      selectedColor: KamrupaTheme.fbBlue,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? KamrupaTheme.fbBlue : KamrupaTheme.borderGray,
      ),
      shape: const StadiumBorder(),
    );
  }

  Widget _groupCard(GroupModel g) {
    final cover = ApiClient.instance.resolveMediaUrl(g.coverUrl);
    final categoryText = (g.category ?? '').trim();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _GroupDetailScreen(
              group: g,
              currentUser: widget.currentUser,
              onOpenProfile: widget.onOpenProfile,
              onChanged: _load,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 130,
                  width: double.infinity,
                  decoration: const BoxDecoration(gradient: KamrupaTheme.brandGradient),
                  child: cover.isNotEmpty
                      ? Image.network(
                          cover,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.groups, size: 44, color: Colors.white70),
                          ),
                        )
                      : const Center(
                          child: Icon(Icons.groups, size: 44, color: Colors.white70),
                        ),
                ),
                Positioned(
                  left: 14,
                  bottom: -24,
                  child: _GroupSquareAvatar(
                    url: g.avatarUrl,
                    name: g.name,
                    size: 62,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 32, 14, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          g.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: KamrupaTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              g.isPrivate ? Icons.lock_outline : Icons.public,
                              size: 14,
                              color: KamrupaTheme.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${g.isPrivate ? 'Private' : 'Public'}${categoryText.isNotEmpty ? ' • $categoryText' : ''} • ${g.membersCount} ${g.membersCount == 1 ? 'member' : 'members'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: KamrupaTheme.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () async {
                      await ApiClient.instance.toggleJoinGroup(g.id, g.isMember);
                      _load();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: g.isMember ? KamrupaTheme.bgGray : KamrupaTheme.fbBlue,
                      foregroundColor: g.isMember ? KamrupaTheme.textPrimary : Colors.white,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    child: Text(
                      g.isMember ? 'Joined' : 'Join group',
                      style: const TextStyle(fontWeight: FontWeight.w600),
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

  Widget _pageCard(PageModel p) {
    final cover = ApiClient.instance.resolveMediaUrl(p.coverUrl);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _PageDetailScreen(
              page: p,
              currentUser: widget.currentUser,
              onOpenProfile: widget.onOpenProfile,
              onChanged: _load,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 110,
              width: double.infinity,
              decoration: const BoxDecoration(gradient: KamrupaTheme.brandGradient),
              child: cover.isNotEmpty
                  ? Image.network(cover, fit: BoxFit.cover)
                  : const Center(
                      child: Icon(Icons.flag_outlined, size: 42, color: Colors.white70),
                    ),
            ),
            ListTile(
              leading: UserAvatar(url: p.avatarUrl, name: p.name, radius: 22),
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${p.category} • ${p.followersCount} followers'),
              trailing: FilledButton(
                onPressed: () async {
                  await ApiClient.instance.toggleFollowPage(p.id, p.isFollowing);
                  _load();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: p.isFollowing ? KamrupaTheme.bgGray : KamrupaTheme.fbBlue,
                  foregroundColor: p.isFollowing ? KamrupaTheme.textPrimary : Colors.white,
                ),
                child: Text(p.isFollowing ? 'Following' : 'Follow'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupSquareAvatar extends StatelessWidget {
  final String? url;
  final String name;
  final double size;

  const _GroupSquareAvatar({
    required this.url,
    required this.name,
    this.size = 64,
  });

  String get _initials {
    final base = name.trim();
    if (base.isEmpty) return 'G';
    final parts = base.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return base.substring(0, base.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final resolved = ApiClient.instance.resolveMediaUrl(url);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Container(
          decoration: const BoxDecoration(gradient: KamrupaTheme.brandGradient),
          child: resolved.isNotEmpty
              ? Image.network(
                  resolved,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _fallback(),
                )
              : _fallback(),
        ),
      ),
    );
  }

  Widget _fallback() {
    return Center(
      child: Text(
        _initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.34,
        ),
      ),
    );
  }
}

class _CreatePageSheet extends StatefulWidget {
  final VoidCallback onCreated;
  const _CreatePageSheet({required this.onCreated});

  @override
  State<_CreatePageSheet> createState() => _CreatePageSheetState();
}

class _CreatePageSheetState extends State<_CreatePageSheet> {
  final _picker = ImagePicker();
  final _name = TextEditingController();
  final _category = TextEditingController(text: 'Community');
  final _desc = TextEditingController();
  String? _avatarPath;
  String? _coverPath;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      String? avatarUrl;
      String? coverUrl;
      if (_avatarPath != null) {
        final r = await ApiClient.instance.uploadFile('/posts/upload', _avatarPath!);
        avatarUrl = r['url'] as String?;
      }
      if (_coverPath != null) {
        final r = await ApiClient.instance.uploadFile('/posts/upload', _coverPath!);
        coverUrl = r['url'] as String?;
      }
      await ApiClient.instance.createPage({
        'name': _name.text.trim(),
        'category': _category.text.trim().isEmpty ? 'Community' : _category.text.trim(),
        'description': _desc.text.trim(),
        'avatar_url': ?avatarUrl,
        'cover_url': ?coverUrl,
      });
      if (!mounted) return;
      widget.onCreated();
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Create Page', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Page Name')),
            const SizedBox(height: 10),
            TextField(controller: _category, decoration: const InputDecoration(labelText: 'Category')),
            const SizedBox(height: 10),
            TextField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final f = await _picker.pickImage(source: ImageSource.gallery);
                      if (f != null) setState(() => _avatarPath = f.path);
                    },
                    icon: Icon(_avatarPath == null ? Icons.account_circle_outlined : Icons.check_circle, color: KamrupaTheme.fbBlue),
                    label: Text(_avatarPath == null ? 'Select Profile Photo' : 'Photo Selected'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final f = await _picker.pickImage(source: ImageSource.gallery);
                      if (f != null) setState(() => _coverPath = f.path);
                    },
                    icon: Icon(_coverPath == null ? Icons.panorama_outlined : Icons.check_circle, color: KamrupaTheme.fbBlue),
                    label: Text(_coverPath == null ? 'Select Cover' : 'Cover Selected'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(backgroundColor: KamrupaTheme.fbBlue),
              child: _saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Create Page'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateGroupWizard extends StatefulWidget {
  final VoidCallback onCreated;
  const _CreateGroupWizard({required this.onCreated});

  @override
  State<_CreateGroupWizard> createState() => _CreateGroupWizardState();
}

class _CreateGroupWizardState extends State<_CreateGroupWizard> {
  final _picker = ImagePicker();
  int _step = 0;
  final _name = TextEditingController();
  final _category = TextEditingController(text: 'Community & Culture');
  final _desc = TextEditingController();
  bool _isPrivate = false;
  String? _avatarPath;
  String? _coverPath;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      String? avatarUrl;
      String? coverUrl;
      if (_avatarPath != null) {
        final r = await ApiClient.instance.uploadFile('/posts/upload', _avatarPath!);
        avatarUrl = r['url'] as String?;
      }
      if (_coverPath != null) {
        final r = await ApiClient.instance.uploadFile('/posts/upload', _coverPath!);
        coverUrl = r['url'] as String?;
      }
      await ApiClient.instance.createGroup({
        'name': _name.text.trim(),
        'category': _category.text.trim(),
        'description': _desc.text.trim(),
        'is_private': _isPrivate,
        'avatar_url': ?avatarUrl,
        'cover_url': ?coverUrl,
      });
      if (!mounted) return;
      widget.onCreated();
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Create Group • Step ${_step + 1} of 4',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (_step + 1) / 4,
                minHeight: 5,
                color: KamrupaTheme.fbBlue,
                backgroundColor: KamrupaTheme.borderGray,
              ),
            ),
            const SizedBox(height: 16),
            if (_step == 0) ...[
              Center(
                child: GestureDetector(
                  onTap: () async {
                    final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 88);
                    if (f != null) setState(() => _avatarPath = f.path);
                  },
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: KamrupaTheme.bgGray,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: KamrupaTheme.borderGray, width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _avatarPath != null
                        ? Image.file(File(_avatarPath!), fit: BoxFit.cover)
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_outlined, size: 28, color: KamrupaTheme.fbBlue),
                              SizedBox(height: 4),
                              Text('Photo', style: TextStyle(fontSize: 12, color: KamrupaTheme.textSecondary)),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 88);
                  if (f != null) setState(() => _avatarPath = f.path);
                },
                icon: Icon(
                  _avatarPath == null ? Icons.add_a_photo_outlined : Icons.check_circle,
                  color: KamrupaTheme.fbBlue,
                ),
                label: Text(_avatarPath == null ? 'Upload Group Photo' : 'Change Group Photo'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Group Name',
                  hintText: 'Name your group',
                ),
              ),
            ] else if (_step == 1) ...[
              TextField(
                controller: _category,
                decoration: const InputDecoration(labelText: 'Group Category'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _desc,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Group Description',
                  hintText: 'Tell people what this group is about',
                ),
              ),
            ] else if (_step == 2) ...[
              const Text(
                'Choose privacy',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const SizedBox(height: 6),
              RadioGroup<bool>(
                groupValue: _isPrivate,
                onChanged: (v) => setState(() => _isPrivate = v ?? false),
                child: const Column(
                  children: [
                    RadioListTile<bool>(
                      value: false,
                      title: Text('Public'),
                      subtitle: Text('Anyone can see who is in the group and what they post.'),
                      secondary: Icon(Icons.public),
                    ),
                    RadioListTile<bool>(
                      value: true,
                      title: Text('Private'),
                      subtitle: Text('Only members can see who is in the group and what they post.'),
                      secondary: Icon(Icons.lock_outline),
                    ),
                  ],
                ),
              ),
            ] else ...[
              if (_coverPath != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(_coverPath!),
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 10),
              ] else
                Container(
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: KamrupaTheme.brandGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(Icons.panorama_outlined, size: 40, color: Colors.white70),
                  ),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 88);
                  if (f != null) setState(() => _coverPath = f.path);
                },
                icon: Icon(
                  _coverPath == null ? Icons.panorama_outlined : Icons.check_circle,
                  color: KamrupaTheme.fbBlue,
                ),
                label: Text(_coverPath == null ? 'Upload Cover Picture' : 'Change Cover Picture'),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('Back'),
                    ),
                  ),
                if (_step > 0) const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving
                        ? null
                        : () {
                            if (_step == 0 && _name.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Please enter a group name')),
                              );
                              return;
                            }
                            if (_step < 3) {
                              setState(() => _step++);
                            } else {
                              _submit();
                            }
                          },
                    style: FilledButton.styleFrom(backgroundColor: KamrupaTheme.fbBlue),
                    child: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(_step < 3 ? 'Next' : 'Create Group'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupDetailScreen extends StatefulWidget {
  final GroupModel group;
  final UserModel currentUser;
  final ValueChanged<int> onOpenProfile;
  final VoidCallback onChanged;

  const _GroupDetailScreen({
    required this.group,
    required this.currentUser,
    required this.onOpenProfile,
    required this.onChanged,
  });

  @override
  State<_GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<_GroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late GroupModel _group;
  late TabController _tabCtrl;
  final _picker = ImagePicker();
  final _postCtrl = TextEditingController();

  List<PostModel> _posts = [];
  List<Map<String, dynamic>> _members = [];
  bool _loadingPosts = true;
  bool _loadingMembers = true;
  bool _togglingJoin = false;
  bool _uploadingMedia = false;
  bool _posting = false;
  String? _pendingMediaUrl;
  String _pendingMediaType = 'image';

  @override
  void initState() {
    super.initState();
    _group = widget.group;
    _tabCtrl = TabController(length: 4, vsync: this);
    _loadPosts();
    _loadMembers();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _postCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPosts() async {
    setState(() => _loadingPosts = true);
    try {
      final posts = await ApiClient.instance.getFeed(groupId: _group.id);
      if (mounted) {
        setState(() {
          _posts = posts;
          _loadingPosts = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingPosts = false);
    }
  }

  Future<void> _loadMembers() async {
    setState(() => _loadingMembers = true);
    try {
      final members = await ApiClient.instance.getGroupMembers(_group.id);
      if (mounted) {
        setState(() {
          _members = members;
          _loadingMembers = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMembers = false);
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([_loadPosts(), _loadMembers()]);
  }

  Future<void> _toggleJoin() async {
    if (_togglingJoin) return;
    setState(() => _togglingJoin = true);
    try {
      final wasMember = _group.isMember;
      await ApiClient.instance.toggleJoinGroup(_group.id, wasMember);
      if (!mounted) return;
      setState(() {
        _group = GroupModel(
          id: _group.id,
          ownerId: _group.ownerId,
          name: _group.name,
          category: _group.category,
          description: _group.description,
          avatarUrl: _group.avatarUrl,
          coverUrl: _group.coverUrl,
          isPrivate: _group.isPrivate,
          membersCount: wasMember
              ? (_group.membersCount > 0 ? _group.membersCount - 1 : 0)
              : _group.membersCount + 1,
          isMember: !wasMember,
          createdAt: _group.createdAt,
        );
      });
      widget.onChanged();
      _loadMembers();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _togglingJoin = false);
    }
  }

  Future<void> _pickMedia({required bool isVideo}) async {
    final f = isVideo
        ? await _picker.pickVideo(source: ImageSource.gallery)
        : await _picker.pickImage(source: ImageSource.gallery, imageQuality: 88);
    if (f == null) return;
    setState(() => _uploadingMedia = true);
    try {
      final up = await ApiClient.instance.uploadFile('/posts/upload', f.path);
      final url = up['url'] as String?;
      if (!mounted) return;
      if (url != null && url.isNotEmpty) {
        setState(() {
          _pendingMediaUrl = url;
          _pendingMediaType = isVideo ? 'reel' : 'image';
        });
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

  Future<void> _publish() async {
    final text = _postCtrl.text.trim();
    if (text.isEmpty && _pendingMediaUrl == null) return;
    setState(() => _posting = true);
    try {
      await ApiClient.instance.createPost({
        if (text.isNotEmpty) 'caption': text,
        'media_url': ?_pendingMediaUrl,
        if (_pendingMediaUrl != null) 'media_type': _pendingMediaType,
        'group_id': _group.id,
        'visibility': 'public',
      });
      if (!mounted) return;
      _postCtrl.clear();
      setState(() {
        _pendingMediaUrl = null;
        _pendingMediaType = 'image';
      });
      _loadPosts();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  void _openEditSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _EditGroupSheet(
        group: _group,
        onUpdated: (updated) {
          setState(() => _group = updated);
          widget.onChanged();
        },
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Group'),
        content: Text('Are you sure you want to delete "${_group.name}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: KamrupaTheme.dangerRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ApiClient.instance.deleteGroup(_group.id);
      widget.onChanged();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    }
  }

  String _formatDate(String raw) {
    if (raw.trim().isEmpty) return 'Recently';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final g = _group;
    final cover = ApiClient.instance.resolveMediaUrl(g.coverUrl);
    final isOwner = g.ownerId == widget.currentUser.id;

    return Scaffold(
      appBar: AppBar(title: Text(g.name)),
      body: NestedScrollView(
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
                      Container(
                        height: 180,
                        width: double.infinity,
                        decoration: const BoxDecoration(gradient: KamrupaTheme.brandGradient),
                        child: cover.isNotEmpty
                            ? Image.network(
                                cover,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Center(
                                  child: Icon(Icons.groups, size: 56, color: Colors.white70),
                                ),
                              )
                            : const Center(
                                child: Icon(Icons.groups, size: 56, color: Colors.white70),
                              ),
                      ),
                      Positioned(
                        left: 16,
                        bottom: -30,
                        child: _GroupSquareAvatar(
                          url: g.avatarUrl,
                          name: g.name,
                          size: 76,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 40, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          g.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: KamrupaTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              g.isPrivate ? Icons.lock_outline : Icons.public,
                              size: 16,
                              color: KamrupaTheme.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${g.isPrivate ? 'Private' : 'Public'} group • ${g.membersCount} ${g.membersCount == 1 ? 'member' : 'members'}',
                              style: const TextStyle(
                                fontSize: 14,
                                color: KamrupaTheme.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _togglingJoin ? null : _toggleJoin,
                                icon: Icon(
                                  g.isMember ? Icons.check : Icons.group_add_outlined,
                                  size: 18,
                                ),
                                label: Text(g.isMember ? 'Joined' : 'Join group'),
                                style: FilledButton.styleFrom(
                                  backgroundColor:
                                      g.isMember ? KamrupaTheme.bgGray : KamrupaTheme.fbBlue,
                                  foregroundColor:
                                      g.isMember ? KamrupaTheme.textPrimary : Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            if (isOwner) ...[
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: _openEditSheet,
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: KamrupaTheme.textPrimary,
                                  side: const BorderSide(color: KamrupaTheme.borderGray),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.outlined(
                                onPressed: _confirmDelete,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: KamrupaTheme.dangerRed,
                                ),
                                tooltip: 'Delete group',
                                style: IconButton.styleFrom(
                                  side: const BorderSide(color: KamrupaTheme.borderGray),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverTabBarDelegate(
              TabBar(
                controller: _tabCtrl,
                labelColor: KamrupaTheme.fbBlue,
                unselectedLabelColor: KamrupaTheme.textSecondary,
                indicatorColor: KamrupaTheme.fbBlue,
                isScrollable: false,
                tabs: const [
                  Tab(text: 'Discussion'),
                  Tab(text: 'About'),
                  Tab(text: 'Members'),
                  Tab(text: 'Media'),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _buildDiscussionTab(),
            _buildAboutTab(),
            _buildMembersTab(),
            _buildMediaTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscussionTab() {
    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      UserAvatar(
                        url: widget.currentUser.avatarUrl,
                        name: widget.currentUser.displayName,
                        radius: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _postCtrl,
                          maxLines: 3,
                          minLines: 1,
                          decoration: InputDecoration(
                            hintText: 'Write something...',
                            filled: true,
                            fillColor: KamrupaTheme.bgGray,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: const BorderSide(color: KamrupaTheme.fbBlue),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_pendingMediaUrl != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: KamrupaTheme.bgGray,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _pendingMediaType == 'reel'
                                ? Icons.videocam_outlined
                                : Icons.photo_outlined,
                            size: 18,
                            color: KamrupaTheme.fbBlue,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _pendingMediaType == 'reel'
                                  ? 'Video attached'
                                  : 'Photo attached',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: KamrupaTheme.fbBlue,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => setState(() => _pendingMediaUrl = null),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: _uploadingMedia || _posting
                              ? null
                              : () => _pickMedia(isVideo: false),
                          icon: const Icon(Icons.photo_library_outlined, color: KamrupaTheme.fbGreen),
                          label: const Text(
                            'Photo',
                            style: TextStyle(color: KamrupaTheme.textPrimary),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: _uploadingMedia || _posting
                              ? null
                              : () => _pickMedia(isVideo: true),
                          icon: const Icon(Icons.videocam_outlined, color: KamrupaTheme.gamosaRed),
                          label: const Text(
                            'Video',
                            style: TextStyle(color: KamrupaTheme.textPrimary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: (_uploadingMedia || _posting) ? null : _publish,
                        style: FilledButton.styleFrom(
                          backgroundColor: KamrupaTheme.fbBlue,
                          shape: const StadiumBorder(),
                        ),
                        child: _uploadingMedia || _posting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Post'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_loadingPosts)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_posts.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                  'No group posts yet. Start the conversation!',
                  style: TextStyle(color: KamrupaTheme.textSecondary),
                ),
              ),
            )
          else
            for (final p in _posts)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PostCard(
                  post: p,
                  currentUser: widget.currentUser,
                  onRefresh: _loadPosts,
                  onOpenProfile: widget.onOpenProfile,
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildAboutTab() {
    final g = _group;
    final desc = (g.description ?? '').trim();
    final cat = (g.category ?? '').trim();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'About this group',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  desc.isNotEmpty ? desc : 'No description provided.',
                  style: TextStyle(
                    fontSize: 14.5,
                    color: desc.isNotEmpty ? KamrupaTheme.textPrimary : KamrupaTheme.textSecondary,
                  ),
                ),
                const Divider(height: 28),
                _aboutRow(
                  icon: g.isPrivate ? Icons.lock_outline : Icons.public,
                  title: g.isPrivate ? 'Private' : 'Public',
                  subtitle: g.isPrivate
                      ? 'Only members can see who is in the group and what they post.'
                      : 'Anyone can see who is in the group and what they post.',
                ),
                const SizedBox(height: 14),
                _aboutRow(
                  icon: Icons.category_outlined,
                  title: 'Category',
                  subtitle: cat.isNotEmpty ? cat : 'General',
                ),
                const SizedBox(height: 14),
                _aboutRow(
                  icon: Icons.history,
                  title: 'History',
                  subtitle: 'Group created on ${_formatDate(g.createdAt)}',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _aboutRow({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: KamrupaTheme.textPrimary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: KamrupaTheme.textSecondary, fontSize: 13.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMembersTab() {
    if (_loadingMembers) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_members.isEmpty) {
      return const Center(
        child: Text(
          'No members found.',
          style: TextStyle(color: KamrupaTheme.textSecondary),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadMembers,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _members.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final m = _members[index];
          final userId = (m['user_id'] as num?)?.toInt() ?? 0;
          final username = (m['username'] ?? '') as String;
          final fullName = (m['full_name'] ?? '') as String;
          final role = ((m['role'] ?? 'member') as String).toLowerCase();
          final displayName = fullName.trim().isNotEmpty ? fullName : username;
          final isAdmin = role == 'admin' || userId == _group.ownerId;

          return Card(
            child: ListTile(
              onTap: userId > 0 ? () => widget.onOpenProfile(userId) : null,
              leading: UserAvatar(
                url: m['avatar_url'] as String?,
                name: displayName,
                radius: 22,
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: KamrupaTheme.fbBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Admin',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: KamrupaTheme.fbBlue,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              subtitle: Text('@$username'),
              trailing: const Icon(Icons.chevron_right, color: KamrupaTheme.textSecondary),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMediaTab() {
    if (_loadingPosts) {
      return const Center(child: CircularProgressIndicator());
    }
    final mediaPosts = _posts
        .where((p) => (p.mediaUrl ?? '').isNotEmpty && p.mediaType == 'image')
        .toList();
    if (mediaPosts.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.photo_library_outlined, size: 46, color: KamrupaTheme.textSecondary),
            SizedBox(height: 8),
            Text(
              'No photos shared in this group yet.',
              style: TextStyle(color: KamrupaTheme.textSecondary),
            ),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: mediaPosts.length,
      itemBuilder: (context, index) {
        final url = ApiClient.instance.resolveMediaUrl(mediaPosts[index].mediaUrl);
        return InkWell(
          onTap: () {
            showDialog(
              context: context,
              builder: (_) => Dialog(
                backgroundColor: Colors.black,
                insetPadding: const EdgeInsets.all(12),
                child: Stack(
                  children: [
                    InteractiveViewer(
                      child: Image.network(url, fit: BoxFit.contain),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: KamrupaTheme.bgGray,
                child: const Icon(Icons.broken_image_outlined, color: KamrupaTheme.textSecondary),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _SliverTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          Expanded(child: tabBar),
          const Divider(height: 1, thickness: 1, color: KamrupaTheme.borderGray),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) => false;
}

class _EditGroupSheet extends StatefulWidget {
  final GroupModel group;
  final ValueChanged<GroupModel> onUpdated;

  const _EditGroupSheet({
    required this.group,
    required this.onUpdated,
  });

  @override
  State<_EditGroupSheet> createState() => _EditGroupSheetState();
}

class _EditGroupSheetState extends State<_EditGroupSheet> {
  final _picker = ImagePicker();
  late TextEditingController _name;
  late TextEditingController _category;
  late TextEditingController _desc;
  late bool _isPrivate;
  String? _avatarPath;
  String? _coverPath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.group.name);
    _category = TextEditingController(text: widget.group.category ?? '');
    _desc = TextEditingController(text: widget.group.description ?? '');
    _isPrivate = widget.group.isPrivate;
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Group name cannot be empty')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      String? avatarUrl;
      String? coverUrl;
      if (_avatarPath != null) {
        final r = await ApiClient.instance.uploadFile('/posts/upload', _avatarPath!);
        avatarUrl = r['url'] as String?;
      }
      if (_coverPath != null) {
        final r = await ApiClient.instance.uploadFile('/posts/upload', _coverPath!);
        coverUrl = r['url'] as String?;
      }
      final updated = await ApiClient.instance.updateGroup(widget.group.id, {
        'name': name,
        'category': _category.text.trim(),
        'description': _desc.text.trim(),
        'is_private': _isPrivate,
        'avatar_url': ?avatarUrl,
        'cover_url': ?coverUrl,
      });
      if (!mounted) return;
      widget.onUpdated(updated);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingCover = ApiClient.instance.resolveMediaUrl(widget.group.coverUrl);
    final existingAvatar = ApiClient.instance.resolveMediaUrl(widget.group.avatarUrl);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  'Edit Group',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Group Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _category,
              decoration: const InputDecoration(labelText: 'Category'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _desc,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 10),
            RadioGroup<bool>(
              groupValue: _isPrivate,
              onChanged: (v) => setState(() => _isPrivate = v ?? false),
              child: const Column(
                children: [
                  RadioListTile<bool>(
                    value: false,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Public'),
                    secondary: Icon(Icons.public),
                  ),
                  RadioListTile<bool>(
                    value: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Private'),
                    secondary: Icon(Icons.lock_outline),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      if (_avatarPath != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            File(_avatarPath!),
                            height: 70,
                            width: 70,
                            fit: BoxFit.cover,
                          ),
                        )
                      else if (existingAvatar.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            existingAvatar,
                            height: 70,
                            width: 70,
                            fit: BoxFit.cover,
                          ),
                        ),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final f = await _picker.pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 88,
                          );
                          if (f != null) setState(() => _avatarPath = f.path);
                        },
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: Text(_avatarPath == null ? 'Group Photo' : 'New Photo'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    children: [
                      if (_coverPath != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            File(_coverPath!),
                            height: 70,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      else if (existingCover.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            existingCover,
                            height: 70,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final f = await _picker.pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 88,
                          );
                          if (f != null) setState(() => _coverPath = f.path);
                        },
                        icon: const Icon(Icons.panorama_outlined, size: 18),
                        label: Text(_coverPath == null ? 'Cover Photo' : 'New Cover'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: KamrupaTheme.fbBlue,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageDetailScreen extends StatefulWidget {
  final PageModel page;
  final UserModel currentUser;
  final ValueChanged<int> onOpenProfile;
  final VoidCallback onChanged;

  const _PageDetailScreen({
    required this.page,
    required this.currentUser,
    required this.onOpenProfile,
    required this.onChanged,
  });

  @override
  State<_PageDetailScreen> createState() => _PageDetailScreenState();
}

class _PageDetailScreenState extends State<_PageDetailScreen> {
  final _postCtrl = TextEditingController();
  List<PostModel> _posts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  @override
  void dispose() {
    _postCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPosts() async {
    setState(() => _loading = true);
    try {
      final posts = await ApiClient.instance.getFeed(pageId: widget.page.id);
      if (mounted) {
        setState(() {
          _posts = posts;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _publish() async {
    if (_postCtrl.text.trim().isEmpty) return;
    await ApiClient.instance.createPost({
      'caption': _postCtrl.text.trim(),
      'page_id': widget.page.id,
      'visibility': 'public',
    });
    _postCtrl.clear();
    _loadPosts();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.page;
    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: RefreshIndicator(
        onRefresh: _loadPosts,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('${p.category} • ${p.followersCount} followers'),
                    if ((p.description ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(p.description!),
                    ],
                  ],
                ),
              ),
            ),
            if (p.ownerId == widget.currentUser.id) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _postCtrl,
                          decoration: const InputDecoration(hintText: 'Post an update as this page...'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _publish,
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
            else if (_posts.isEmpty)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No page posts yet')))
            else
              for (final post in _posts)
                PostCard(
                  post: post,
                  currentUser: widget.currentUser,
                  onRefresh: _loadPosts,
                  onOpenProfile: widget.onOpenProfile,
                ),
          ],
        ),
      ),
    );
  }
}
