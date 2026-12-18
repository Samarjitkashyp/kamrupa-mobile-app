import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/avatar.dart';

class FriendsScreen extends StatefulWidget {
  final UserModel currentUser;
  final ValueChanged<int> onOpenProfile;

  const FriendsScreen({
    super.key,
    required this.currentUser,
    required this.onOpenProfile,
  });

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<UserBrief> _friends = [];
  List<UserBrief> _incoming = [];
  List<UserBrief> _sent = [];
  List<UserModel> _discover = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_friends.isEmpty && _incoming.isEmpty && _sent.isEmpty && _discover.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      final res = await Future.wait<dynamic>([
        ApiClient.instance.getFriends(),
        ApiClient.instance.getIncomingFriendRequests(),
        ApiClient.instance.getSentFriendRequests(),
        ApiClient.instance.discoverUsers(q: _searchCtrl.text.trim()),
      ]);
      if (!mounted) return;
      setState(() {
        _friends = res[0] as List<UserBrief>;
        _incoming = res[1] as List<UserBrief>;
        _sent = res[2] as List<UserBrief>;
        _discover = (res[3] as List<UserModel>)
            .where((u) => u.id != widget.currentUser.id)
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final friendIds = _friends.map((e) => e.id).toSet();
    final incomingIds = _incoming.map((e) => e.id).toSet();
    final sentIds = _sent.map((e) => e.id).toSet();

    return Column(
      children: [
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabCtrl,
            labelColor: KamrupaTheme.fbBlue,
            unselectedLabelColor: KamrupaTheme.textSecondary,
            indicatorColor: KamrupaTheme.fbBlue,
            tabs: [
              Tab(text: 'Requests (${_incoming.length})'),
              Tab(text: 'Friends (${_friends.length})'),
              const Tab(text: 'Discover'),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: _tabCtrl,
                  children: [
                    // Requests
                    RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          if (_incoming.isEmpty && _sent.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(32),
                              child: Center(child: Text('No pending friend requests')),
                            ),
                          if (_incoming.isNotEmpty) ...[
                            const Text('Incoming Requests', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            for (final u in _incoming)
                              Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: UserAvatar(url: u.avatarUrl, name: u.displayName),
                                  title: Text(u.displayName),
                                  subtitle: Text('@${u.username}'),
                                  onTap: () => widget.onOpenProfile(u.id),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      FilledButton(
                                        onPressed: () async {
                                          await ApiClient.instance.acceptFriendRequest(u.id);
                                          _load();
                                        },
                                        style: FilledButton.styleFrom(backgroundColor: KamrupaTheme.fbBlue),
                                        child: const Text('Accept'),
                                      ),
                                      const SizedBox(width: 6),
                                      OutlinedButton(
                                        onPressed: () async {
                                          await ApiClient.instance.rejectFriendRequest(u.id);
                                          _load();
                                        },
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                          if (_sent.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text('Sent Requests', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            for (final u in _sent)
                              Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: UserAvatar(url: u.avatarUrl, name: u.displayName),
                                  title: Text(u.displayName),
                                  subtitle: Text('@${u.username}'),
                                  trailing: const Chip(label: Text('Requested')),
                                  onTap: () => widget.onOpenProfile(u.id),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    // Friends
                    RefreshIndicator(
                      onRefresh: _load,
                      child: _friends.isEmpty
                          ? const Center(child: Text('No friends yet. Discover people to connect!'))
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _friends.length,
                              itemBuilder: (_, i) {
                                final u = _friends[i];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: UserAvatar(url: u.avatarUrl, name: u.displayName),
                                    title: Text(u.displayName),
                                    subtitle: Text('@${u.username}'),
                                    onTap: () => widget.onOpenProfile(u.id),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.chat_bubble_outline, color: KamrupaTheme.fbBlue),
                                          onPressed: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => ChatScreen(
                                                currentUser: widget.currentUser,
                                                peerId: u.id,
                                                peerName: u.displayName,
                                                peerAvatarUrl: u.avatarUrl,
                                              ),
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.person_remove_outlined, color: KamrupaTheme.dangerRed),
                                          onPressed: () async {
                                            await ApiClient.instance.unfriend(u.id);
                                            _load();
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    // Discover
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: TextField(
                            controller: _searchCtrl,
                            onSubmitted: (_) => _load(),
                            decoration: InputDecoration(
                              hintText: 'Search people by name or username...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.arrow_forward),
                                onPressed: _load,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              itemCount: _discover.length,
                              itemBuilder: (_, i) {
                                final u = _discover[i];
                                final isFriend = friendIds.contains(u.id);
                                final isIncoming = incomingIds.contains(u.id);
                                final isSent = sentIds.contains(u.id);
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: UserAvatar(url: u.avatarUrl, name: u.displayName),
                                    title: Text(u.displayName),
                                    subtitle: Text('@${u.username}'),
                                    onTap: () => widget.onOpenProfile(u.id),
                                    trailing: isFriend
                                        ? const Chip(label: Text('Friends'))
                                        : isSent
                                            ? const Chip(label: Text('Requested'))
                                            : isIncoming
                                                ? FilledButton(
                                                    onPressed: () async {
                                                      await ApiClient.instance.acceptFriendRequest(u.id);
                                                      _load();
                                                    },
                                                    child: const Text('Accept'),
                                                  )
                                                : FilledButton(
                                                    onPressed: () async {
                                                      await ApiClient.instance.sendFriendRequest(u.id);
                                                      _load();
                                                    },
                                                    style: FilledButton.styleFrom(backgroundColor: KamrupaTheme.fbBlue),
                                                    child: const Text('Add Friend'),
                                                  ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class ConversationsScreen extends StatefulWidget {
  final UserModel currentUser;
  const ConversationsScreen({super.key, required this.currentUser});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  List<ConversationModel> _convos = [];
  List<UserBrief> _friends = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_convos.isEmpty && _friends.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      final res = await Future.wait<dynamic>([
        ApiClient.instance.getConversations(),
        ApiClient.instance.getFriends(),
      ]);
      if (!mounted) return;
      setState(() {
        _convos = res[0] as List<ConversationModel>;
        _friends = res[1] as List<UserBrief>;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (_friends.isNotEmpty) ...[
                    const Text('Friends', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 86,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _friends.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (_, i) {
                          final f = _friends[i];
                          return GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  currentUser: widget.currentUser,
                                  peerId: f.id,
                                  peerName: f.displayName,
                                  peerAvatarUrl: f.avatarUrl,
                                ),
                              ),
                            ).then((_) => _load()),
                            child: Column(
                              children: [
                                UserAvatar(url: f.avatarUrl, name: f.displayName, radius: 26),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 64,
                                  child: Text(
                                    f.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(),
                  ],
                  const Text('Recent Chats', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_convos.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No conversations yet')),
                    )
                  else
                    for (final c in _convos)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: UserAvatar(
                            url: null,
                            name: c.fullName ?? c.username,
                          ),
                          title: Text(c.fullName ?? c.username),
                          subtitle: Text(
                            c.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: c.unreadCount > 0
                              ? CircleAvatar(
                                  radius: 11,
                                  backgroundColor: KamrupaTheme.fbBlue,
                                  child: Text(
                                    '${c.unreadCount}',
                                    style: const TextStyle(fontSize: 11, color: Colors.white),
                                  ),
                                )
                              : null,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                currentUser: widget.currentUser,
                                peerId: c.userId,
                                peerName: c.fullName ?? c.username,
                              ),
                            ),
                          ).then((_) => _load()),
                        ),
                      ),
                ],
              ),
            ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final UserModel currentUser;
  final int peerId;
  final String peerName;
  final String? peerAvatarUrl;

  const ChatScreen({
    super.key,
    required this.currentUser,
    required this.peerId,
    required this.peerName,
    this.peerAvatarUrl,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _msgCtrl = TextEditingController();
  List<MessageModel> _messages = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final msgs = await ApiClient.instance.getMessages(widget.peerId);
      if (mounted) {
        setState(() {
          _messages = msgs;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();
    await ApiClient.instance.sendMessage(widget.peerId, text);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            UserAvatar(
              url: widget.peerAvatarUrl,
              name: widget.peerName,
              radius: 16,
            ),
            const SizedBox(width: 10),
            Text(widget.peerName),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = _messages[i];
                      final isMe = m.senderId == widget.currentUser.id;
                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.72,
                          ),
                          decoration: BoxDecoration(
                            color: isMe ? KamrupaTheme.fbBlue : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: isMe ? null : Border.all(color: KamrupaTheme.borderGray),
                          ),
                          child: Text(
                            m.text,
                            style: TextStyle(color: isMe ? Colors.white : KamrupaTheme.textPrimary),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Write a message...'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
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

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<NotificationModel> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_items.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      final list = await ApiClient.instance.getNotifications();
      if (mounted) {
        setState(() {
          _items = list;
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
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              await ApiClient.instance.markAllNotificationsRead();
              _load();
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('No notifications yet'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _items.length,
                  itemBuilder: (_, i) {
                    final n = _items[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      color: n.isRead ? Colors.white : KamrupaTheme.fbBlue.withValues(alpha: 0.06),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: KamrupaTheme.fbBlue.withValues(alpha: 0.12),
                          child: const Icon(Icons.notifications_outlined, color: KamrupaTheme.fbBlue),
                        ),
                        title: Text(n.text),
                        subtitle: Text(n.actorUsername),
                      ),
                    );
                  },
                ),
    );
  }
}
