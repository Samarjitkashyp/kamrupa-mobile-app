import 'dart:async';

import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/avatar.dart';
import 'communities_screen.dart';
import 'dashboard_screen.dart';
import 'feed_screen.dart';
import 'friends_chat_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  final UserModel initialUser;
  final VoidCallback onLogout;

  const HomeShell({
    super.key,
    required this.initialUser,
    required this.onLogout,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late UserModel _user;
  int _tabIndex = 0;
  final Set<int> _visitedTabs = {0};

  // Real-time AJAX search in header
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  final _searchKey = GlobalKey();
  OverlayEntry? _searchOverlay;
  Timer? _searchDebounce;
  List<UserModel> _searchResults = [];
  bool _searching = false;

  void _selectTab(int index) {
    _closeSearchOverlay();
    setState(() {
      _tabIndex = index;
      _visitedTabs.add(index);
    });
  }

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
    _searchFocus.addListener(() {
      if (_searchFocus.hasFocus && _searchCtrl.text.trim().isNotEmpty) {
        _runAjaxSearch(_searchCtrl.text);
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _closeSearchOverlay();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _closeSearchOverlay() {
    _searchOverlay?.remove();
    _searchOverlay = null;
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    if (val.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _searching = false;
      });
      _closeSearchOverlay();
      return;
    }
    setState(() => _searching = true);
    _showOrUpdateSearchOverlay();
    _searchDebounce = Timer(const Duration(milliseconds: 220), () {
      _runAjaxSearch(val);
    });
  }

  Future<void> _runAjaxSearch(String query) async {
    try {
      final list = await ApiClient.instance.discoverUsers(q: query.trim());
      if (!mounted) return;
      setState(() {
        _searchResults = list;
        _searching = false;
      });
      if (_searchFocus.hasFocus && _searchCtrl.text.trim().isNotEmpty) {
        _showOrUpdateSearchOverlay();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _searching = false);
        _showOrUpdateSearchOverlay();
      }
    }
  }

  void _showOrUpdateSearchOverlay() {
    _closeSearchOverlay();
    final box = _searchKey.currentContext?.findRenderObject() as RenderBox?;
    final overlayBox = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlayBox == null) return;

    final pos = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    final top = pos.dy + box.size.height + 6;

    _searchOverlay = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                _searchFocus.unfocus();
                _closeSearchOverlay();
              },
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            top: top,
            child: Material(
              elevation: 8,
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    : _searchResults.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(18),
                            child: Text(
                              'No users found',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: KamrupaTheme.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            itemCount: _searchResults.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final u = _searchResults[i];
                              return ListTile(
                                dense: true,
                                leading: UserAvatar(
                                  url: u.avatarUrl,
                                  name: u.displayName,
                                  radius: 18,
                                ),
                                title: Text(
                                  u.displayName,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text('@${u.username}'),
                                onTap: () {
                                  _searchCtrl.clear();
                                  _searchFocus.unfocus();
                                  _closeSearchOverlay();
                                  _openProfile(u.id);
                                },
                              );
                            },
                          ),
              ),
            ),
          ),
        ],
      ),
    );
    Overlay.of(context).insert(_searchOverlay!);
  }

  void _openProfile(int userId) {
    if (userId == _user.id) {
      _selectTab(4);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userId: userId,
          currentUser: _user,
          onUserUpdated: (u) => setState(() => _user = u),
          onOpenProfile: _openProfile,
        ),
      ),
    );
  }

  void _openSaved() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Saved Posts')),
          body: FeedScreen(
            currentUser: _user,
            savedOnly: true,
            onOpenProfile: _openProfile,
          ),
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          user: _user,
          onUserUpdated: (u) => setState(() => _user = u),
          onOpenSaved: _openSaved,
          onLogout: widget.onLogout,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      FeedScreen(
        currentUser: _user,
        isActiveTab: _tabIndex == 0,
        onOpenProfile: _openProfile,
      ),
      FeedScreen(
        currentUser: _user,
        reelsOnly: true,
        isActiveTab: _tabIndex == 1,
        onOpenProfile: _openProfile,
      ),
      FriendsScreen(currentUser: _user, onOpenProfile: _openProfile),
      CommunitiesScreen(currentUser: _user, onOpenProfile: _openProfile),
      ProfileScreen(
        userId: _user.id,
        currentUser: _user,
        onUserUpdated: (u) => setState(() => _user = u),
        onOpenProfile: _openProfile,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        automaticallyImplyLeading: false,
        titleSpacing: 4,
        title: Builder(
          builder: (ctx) => Row(
            children: [
              IconButton(
                tooltip: 'Menu',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.menu_rounded,
                  color: KamrupaTheme.textPrimary,
                  size: 24,
                ),
                onPressed: () {
                  _closeSearchOverlay();
                  Scaffold.of(ctx).openDrawer();
                },
              ),
              const Text(
                'kamrupa',
                style: TextStyle(
                  color: KamrupaTheme.fbBlue,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  key: _searchKey,
                  height: 36,
                  decoration: BoxDecoration(
                    color: KamrupaTheme.bgGray,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.search_rounded,
                        color: KamrupaTheme.textSecondary,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          focusNode: _searchFocus,
                          onChanged: _onSearchChanged,
                          style: const TextStyle(fontSize: 13.5),
                          decoration: const InputDecoration(
                            hintText: 'Search...',
                            hintStyle: TextStyle(
                              color: KamrupaTheme.textSecondary,
                              fontSize: 13.5,
                            ),
                            isDense: true,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                      if (_searchCtrl.text.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: KamrupaTheme.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _fbHeaderAction(
                tooltip: 'Notifications',
                icon: Icons.notifications_rounded,
                onTap: () {
                  _closeSearchOverlay();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                  );
                },
              ),
              const SizedBox(width: 5),
              _fbHeaderAction(
                tooltip: 'Messages',
                icon: Icons.chat_bubble_rounded,
                onTap: () {
                  _closeSearchOverlay();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ConversationsScreen(currentUser: _user),
                    ),
                  );
                },
              ),
              const SizedBox(width: 6),
            ],
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46.8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTopIconNavBar(),
              Container(height: 0.8, color: KamrupaTheme.borderGray),
            ],
          ),
        ),
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Builder(
                builder: (_) {
                  final coverResolved = ApiClient.instance.resolveMediaUrl(_user.coverUrl);
                  return UserAccountsDrawerHeader(
                    decoration: BoxDecoration(
                      gradient: KamrupaTheme.brandGradient,
                      image: coverResolved.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(coverResolved),
                              fit: BoxFit.cover,
                              colorFilter: ColorFilter.mode(
                                Colors.black.withValues(alpha: 0.35),
                                BlendMode.darken,
                              ),
                            )
                          : null,
                    ),
                    currentAccountPicture: UserAvatar(
                      url: _user.avatarUrl,
                      name: _user.displayName,
                      radius: 28,
                    ),
                    accountName: Text(
                      _user.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    accountEmail: Text('@${_user.username}'),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Profile'),
                onTap: () {
                  Navigator.pop(context);
                  _selectTab(4);
                },
              ),
              ListTile(
                leading: const Icon(Icons.bar_chart_outlined),
                title: const Text('Dashboard'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DashboardScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.bookmark_outline),
                title: const Text('Saved'),
                onTap: () {
                  Navigator.pop(context);
                  _openSaved();
                },
              ),
              ListTile(
                leading: const Icon(Icons.people_outline),
                title: const Text('Friends'),
                onTap: () {
                  Navigator.pop(context);
                  _selectTab(2);
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Settings'),
                onTap: () {
                  Navigator.pop(context);
                  _openSettings();
                },
              ),
              const Spacer(),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: KamrupaTheme.dangerRed),
                title: const Text('Sign Out', style: TextStyle(color: KamrupaTheme.dangerRed)),
                onTap: () async {
                  Navigator.pop(context);
                  await ApiClient.instance.setToken(null);
                  widget.onLogout();
                },
              ),
            ],
          ),
        ),
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          for (var i = 0; i < screens.length; i++)
            _visitedTabs.contains(i) ? screens[i] : const SizedBox.shrink(),
        ],
      ),
    );
  }

  Widget _buildTopIconNavBar() {
    const items = [
      (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
      (icon: Icons.video_library_outlined, activeIcon: Icons.video_library_rounded, label: 'Reels'),
      (icon: Icons.people_outline_rounded, activeIcon: Icons.people_rounded, label: 'Friends'),
      (icon: Icons.groups_outlined, activeIcon: Icons.groups_rounded, label: 'Groups'),
      (icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
    ];

    return SizedBox(
      height: 46,
      child: Row(
        children: List.generate(items.length, (i) {
          final item = items[i];
          final selected = _tabIndex == i;
          return Expanded(
            child: Tooltip(
              message: item.label,
              child: InkWell(
                onTap: () => _selectTab(i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 25,
                        color: selected ? KamrupaTheme.fbBlue : KamrupaTheme.textSecondary,
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 2.5,
                      width: selected ? 44 : 0,
                      decoration: BoxDecoration(
                        color: KamrupaTheme.fbBlue,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _fbHeaderAction({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: KamrupaTheme.borderGray,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, color: KamrupaTheme.textPrimary, size: 20),
          ),
        ),
      ),
    );
  }
}

class _SearchScreen extends StatefulWidget {
  final ValueChanged<int> onOpenProfile;
  const _SearchScreen({required this.onOpenProfile});

  @override
  State<_SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<_SearchScreen> {
  final _ctrl = TextEditingController();
  List<UserModel> _results = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    setState(() => _loading = true);
    try {
      final list = await ApiClient.instance.discoverUsers(q: q.trim());
      if (mounted) {
        setState(() {
          _results = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Search Kamrupa...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: KamrupaTheme.bgGray,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _results.isEmpty
              ? const Center(child: Text('No people found'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _results.length,
                  itemBuilder: (_, i) {
                    final u = _results[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: UserAvatar(url: u.avatarUrl, name: u.displayName),
                        title: Text(
                          u.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text('@${u.username}'),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onOpenProfile(u.id);
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
