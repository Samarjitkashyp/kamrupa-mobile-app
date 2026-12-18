import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/avatar.dart';
import 'dashboard_screen.dart';
import 'friends_chat_screen.dart';

class SettingsScreen extends StatefulWidget {
  final UserModel user;
  final ValueChanged<UserModel> onUserUpdated;
  final VoidCallback onOpenSaved;
  final VoidCallback onLogout;

  const SettingsScreen({
    super.key,
    required this.user,
    required this.onUserUpdated,
    required this.onOpenSaved,
    required this.onLogout,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late UserModel _user;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  bool _updatingPrivacy = false;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user != widget.user) {
      _user = widget.user;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matches(String keywords) {
    if (_query.isEmpty) return true;
    return keywords.toLowerCase().contains(_query);
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? KamrupaTheme.dangerRed : null,
      ),
    );
  }

  Future<void> _togglePrivate(bool val) async {
    if (_updatingPrivacy) return;
    final previous = _user.isPrivate;
    setState(() {
      _updatingPrivacy = true;
      _user = _copyUserWith(isPrivate: val);
    });
    try {
      final updated = await ApiClient.instance.updateMe({'is_private': val});
      if (!mounted) return;
      setState(() {
        _user = updated;
        _updatingPrivacy = false;
      });
      widget.onUserUpdated(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _user = _copyUserWith(isPrivate: previous);
        _updatingPrivacy = false;
      });
      _showSnack('Failed to update privacy setting: $e', isError: true);
    }
  }

  UserModel _copyUserWith({bool? isPrivate}) {
    return UserModel(
      id: _user.id,
      username: _user.username,
      email: _user.email,
      fullName: _user.fullName,
      bio: _user.bio,
      avatarUrl: _user.avatarUrl,
      coverUrl: _user.coverUrl,
      work: _user.work,
      education: _user.education,
      location: _user.location,
      hometown: _user.hometown,
      gender: _user.gender,
      nationality: _user.nationality,
      city: _user.city,
      state: _user.state,
      country: _user.country,
      mobileNumber: _user.mobileNumber,
      postalCode: _user.postalCode,
      isPrivate: isPrivate ?? _user.isPrivate,
      createdAt: _user.createdAt,
    );
  }

  Future<void> _openAccountsCenterSheet() async {
    final updated = await showModalBottomSheet<UserModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AccountsCenterSheet(user: _user),
    );
    if (updated != null && mounted) {
      setState(() => _user = updated);
      widget.onUserUpdated(updated);
      _showSnack('Profile details updated');
    }
  }

  Future<void> _openServerDialog() async {
    final urlCtrl = TextEditingController(text: ApiClient.instance.baseUrl);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Server Connection'),
        content: TextField(
          controller: urlCtrl,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Backend Server URL',
            hintText: 'http://10.0.2.2:8000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final navigator = Navigator.of(ctx);
              await ApiClient.instance.setBaseUrl(urlCtrl.text.trim());
              navigator.pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    urlCtrl.dispose();
    if (saved == true && mounted) {
      setState(() {});
      _showSnack('Server URL updated to ${ApiClient.instance.baseUrl}');
    }
  }

  Future<void> _signOut() async {
    await ApiClient.instance.setToken(null);
    if (!mounted) return;
    Navigator.pop(context);
    widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final showAccounts = _matches(
      'accounts center personal details contact info profile ${_user.displayName} ${_user.username}',
    );
    final showSaved = _matches('saved posts bookmarks preferences');
    final showDashboard = _matches('creator dashboard analytics insights preferences');
    final showNotifications = _matches('notifications alerts preferences');
    final showPreferences = showSaved || showDashboard || showNotifications;

    final showPrivate = _matches(
      'private account audience visibility followers privacy lock',
    );
    final showServer = _matches(
      'server connection url backend api ${ApiClient.instance.baseUrl}',
    );
    final showAbout = _matches('about kamrupa version assam app');
    final showAppServer = showServer || showAbout;

    final showSignOut = _matches('sign out log out logout exit');

    final hasAnyMatch = showAccounts ||
        showPreferences ||
        showPrivate ||
        showAppServer ||
        showSignOut;

    return Scaffold(
      backgroundColor: KamrupaTheme.bgGray,
      appBar: AppBar(
        title: const Text(
          'Settings & privacy',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
        children: [
          _buildSearchBar(),
          const SizedBox(height: 14),
          if (!hasAnyMatch)
            _buildEmptySearch()
          else ...[
            if (showAccounts) ...[
              _buildAccountsCenterCard(),
              const SizedBox(height: 16),
            ],
            if (showPreferences) ...[
              _buildSectionHeader('Preferences'),
              const SizedBox(height: 8),
              _buildCardGroup([
                if (showSaved)
                  _buildNavTile(
                    icon: Icons.bookmark_outline_rounded,
                    iconColor: KamrupaTheme.fbBlue,
                    title: 'Saved Posts',
                    subtitle: 'View posts you saved for later',
                    onTap: () {
                      Navigator.pop(context);
                      widget.onOpenSaved();
                    },
                  ),
                if (showDashboard)
                  _buildNavTile(
                    icon: Icons.insights_rounded,
                    iconColor: KamrupaTheme.assamTeal,
                    title: 'Creator Dashboard',
                    subtitle: 'Track reach, engagement and growth',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DashboardScreen(),
                        ),
                      );
                    },
                  ),
                if (showNotifications)
                  _buildNavTile(
                    icon: Icons.notifications_none_rounded,
                    iconColor: KamrupaTheme.mugaGold,
                    title: 'Notifications',
                    subtitle: 'Manage and view your recent alerts',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      );
                    },
                  ),
              ]),
              const SizedBox(height: 16),
            ],
            if (showPrivate) ...[
              _buildSectionHeader('Audience and visibility'),
              const SizedBox(height: 8),
              _buildCardGroup([
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  secondary: _buildIconBadge(
                    Icons.lock_outline_rounded,
                    KamrupaTheme.fbBlue,
                  ),
                  title: const Text(
                    'Private Account',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: KamrupaTheme.textPrimary,
                    ),
                  ),
                  subtitle: const Text(
                    'Only approved followers can see your posts',
                    style: TextStyle(
                      fontSize: 13,
                      color: KamrupaTheme.textSecondary,
                    ),
                  ),
                  activeThumbColor: KamrupaTheme.fbBlue,
                  value: _user.isPrivate,
                  onChanged: _updatingPrivacy ? null : _togglePrivate,
                ),
              ]),
              const SizedBox(height: 16),
            ],
            if (showAppServer) ...[
              _buildSectionHeader('App & Server'),
              const SizedBox(height: 8),
              _buildCardGroup([
                if (showServer)
                  _buildNavTile(
                    icon: Icons.dns_outlined,
                    iconColor: KamrupaTheme.textPrimary,
                    title: 'Server Connection',
                    subtitle: ApiClient.instance.baseUrl,
                    onTap: _openServerDialog,
                  ),
                if (showAbout)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    leading: _buildIconBadge(
                      Icons.info_outline_rounded,
                      KamrupaTheme.textSecondary,
                    ),
                    title: const Text(
                      'About Kamrupa',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: KamrupaTheme.textPrimary,
                      ),
                    ),
                    subtitle: const Text(
                      'Version 1.0.0 • Built for Assam',
                      style: TextStyle(
                        fontSize: 13,
                        color: KamrupaTheme.textSecondary,
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 16),
            ],
            if (showSignOut) _buildSignOutCard(),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: KamrupaTheme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: KamrupaTheme.borderGray),
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        decoration: InputDecoration(
          hintText: 'Search settings',
          hintStyle: const TextStyle(
            color: KamrupaTheme.textSecondary,
            fontSize: 15,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: KamrupaTheme.textSecondary,
          ),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: KamrupaTheme.textSecondary,
                  ),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                )
              : null,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptySearch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      decoration: BoxDecoration(
        color: KamrupaTheme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KamrupaTheme.borderGray),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 40,
            color: KamrupaTheme.textSecondary,
          ),
          const SizedBox(height: 10),
          Text(
            'No settings found for "$_query"',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: KamrupaTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try searching for privacy, server, saved, or notifications.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: KamrupaTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountsCenterCard() {
    return Material(
      color: KamrupaTheme.cardBg,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _openAccountsCenterSheet,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: KamrupaTheme.borderGray),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  gradient: KamrupaTheme.brandGradient,
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      color: Colors.white,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Accounts Center',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Spacer(),
                    Text(
                      'Manage',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    UserAvatar(
                      url: _user.avatarUrl,
                      name: _user.displayName,
                      radius: 26,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _user.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: KamrupaTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@${_user.username}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: KamrupaTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Personal details, contact info & profile',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: KamrupaTheme.fbBlue,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: KamrupaTheme.textSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: KamrupaTheme.textSecondary,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _buildCardGroup(List<Widget> children) {
    final separated = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        separated.add(
          const Divider(
            height: 1,
            indent: 58,
            endIndent: 14,
            color: KamrupaTheme.borderGray,
          ),
        );
      }
      separated.add(children[i]);
    }
    return Container(
      decoration: BoxDecoration(
        color: KamrupaTheme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KamrupaTheme.borderGray),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: separated),
    );
  }

  Widget _buildNavTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: _buildIconBadge(icon, iconColor),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: KamrupaTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 13,
          color: KamrupaTheme.textSecondary,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: KamrupaTheme.textSecondary,
      ),
    );
  }

  Widget _buildIconBadge(IconData icon, Color color) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: KamrupaTheme.bgGray,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _buildSignOutCard() {
    return Container(
      decoration: BoxDecoration(
        color: KamrupaTheme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KamrupaTheme.borderGray),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: _signOut,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: KamrupaTheme.dangerRed.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.logout_rounded,
            color: KamrupaTheme.dangerRed,
            size: 20,
          ),
        ),
        title: const Text(
          'Sign Out',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: KamrupaTheme.dangerRed,
          ),
        ),
        subtitle: const Text(
          'Sign out of your Kamrupa account on this device',
          style: TextStyle(
            fontSize: 12.5,
            color: KamrupaTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _AccountsCenterSheet extends StatefulWidget {
  final UserModel user;

  const _AccountsCenterSheet({required this.user});

  @override
  State<_AccountsCenterSheet> createState() => _AccountsCenterSheetState();
}

class _AccountsCenterSheetState extends State<_AccountsCenterSheet> {
  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _workCtrl;
  late final TextEditingController _educationCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _countryCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _postalCtrl;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _fullNameCtrl = TextEditingController(text: u.fullName ?? '');
    _bioCtrl = TextEditingController(text: u.bio ?? '');
    _workCtrl = TextEditingController(text: u.work ?? '');
    _educationCtrl = TextEditingController(text: u.education ?? '');
    _cityCtrl = TextEditingController(text: u.city ?? '');
    _stateCtrl = TextEditingController(text: u.state ?? '');
    _countryCtrl = TextEditingController(text: u.country ?? '');
    _mobileCtrl = TextEditingController(text: u.mobileNumber ?? '');
    _postalCtrl = TextEditingController(text: u.postalCode ?? '');
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _bioCtrl.dispose();
    _workCtrl.dispose();
    _educationCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _countryCtrl.dispose();
    _mobileCtrl.dispose();
    _postalCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final updated = await ApiClient.instance.updateMe({
        'full_name': _fullNameCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
        'work': _workCtrl.text.trim(),
        'education': _educationCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'state': _stateCtrl.text.trim(),
        'country': _countryCtrl.text.trim(),
        'mobile_number': _mobileCtrl.text.trim(),
        'postal_code': _postalCtrl.text.trim(),
      });
      if (!mounted) return;
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Failed to save changes: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: KamrupaTheme.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: KamrupaTheme.borderGray,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: KamrupaTheme.fbBlue,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Accounts Center',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: KamrupaTheme.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: KamrupaTheme.borderGray),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + bottomInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: KamrupaTheme.dangerRed.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: KamrupaTheme.dangerRed.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: KamrupaTheme.dangerRed,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _field(_fullNameCtrl, 'Full Name', Icons.person_outline_rounded),
                  const SizedBox(height: 12),
                  _field(
                    _bioCtrl,
                    'Bio',
                    Icons.notes_rounded,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  _field(_workCtrl, 'Work', Icons.work_outline_rounded),
                  const SizedBox(height: 12),
                  _field(_educationCtrl, 'Education', Icons.school_outlined),
                  const SizedBox(height: 12),
                  _field(_cityCtrl, 'City', Icons.location_city_outlined),
                  const SizedBox(height: 12),
                  _field(_stateCtrl, 'State', Icons.map_outlined),
                  const SizedBox(height: 12),
                  _field(_countryCtrl, 'Country', Icons.public_outlined),
                  const SizedBox(height: 12),
                  _field(
                    _mobileCtrl,
                    'Mobile Number',
                    Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    _postalCtrl,
                    'Postal Code',
                    Icons.markunread_mailbox_outlined,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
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
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save Changes',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
      ),
    );
  }
}
