import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';

class AuthScreen extends StatefulWidget {
  final ValueChanged<UserModel> onAuthenticated;

  const AuthScreen({super.key, required this.onAuthenticated});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  int _step = 1;
  bool _submitting = false;
  bool _uploadingAvatar = false;
  String? _error;

  // Login
  final _loginUserCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();
  bool _showLoginPass = false;

  // 4-step Registration
  String? _avatarUrl;
  String? _localAvatarPath;
  final _fullNameCtrl = TextEditingController();
  late String _salt;
  String _gender = 'Male';
  final _nationalityCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _postalCtrl = TextEditingController();
  final _regPassCtrl = TextEditingController();
  bool _showRegPass = false;

  @override
  void initState() {
    super.initState();
    _salt = _makeSalt();
  }

  @override
  void dispose() {
    _loginUserCtrl.dispose();
    _loginPassCtrl.dispose();
    _fullNameCtrl.dispose();
    _nationalityCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _countryCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _postalCtrl.dispose();
    _regPassCtrl.dispose();
    super.dispose();
  }

  String _makeSalt() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rnd = Random();
    return List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  String get _generatedUsername {
    final words = _fullNameCtrl.text.trim().split(RegExp(r'\s+'));
    final first = words.isNotEmpty ? words.first : '';
    final clean = first.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final prefix = clean.length >= 2 ? clean.substring(0, 2) : '${clean}us'.substring(0, 2);
    return '${prefix}_$_salt';
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    setState(() {
      _localAvatarPath = picked.path;
      _uploadingAvatar = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.uploadFile('/auth/upload-avatar', picked.path, auth: false);
      if (mounted) {
        setState(() => _avatarUrl = res['url'] as String?);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _submitLogin() async {
    if (_loginUserCtrl.text.trim().isEmpty || _loginPassCtrl.text.isEmpty) {
      setState(() => _error = 'Please enter username/email and password.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final user = await ApiClient.instance.login(
        _loginUserCtrl.text.trim(),
        _loginPassCtrl.text,
      );
      widget.onAuthenticated(user);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _nextStep() {
    setState(() => _error = null);
    if (_step == 1 && _fullNameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your full name.');
      return;
    }
    if (_step == 2 &&
        (_nationalityCtrl.text.trim().isEmpty || _cityCtrl.text.trim().isEmpty)) {
      setState(() => _error = 'Please enter nationality and city.');
      return;
    }
    if (_step == 3 &&
        (_stateCtrl.text.trim().isEmpty ||
            _countryCtrl.text.trim().isEmpty ||
            _mobileCtrl.text.trim().isEmpty)) {
      setState(() => _error = 'Please fill state, country, and mobile number.');
      return;
    }
    setState(() => _step = min(4, _step + 1));
  }

  Future<void> _submitRegister() async {
    if (_emailCtrl.text.trim().isEmpty ||
        _postalCtrl.text.trim().isEmpty ||
        _regPassCtrl.text.length < 6) {
      setState(() => _error = 'Enter valid email, postal code, and password (min 6 chars).');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final user = await ApiClient.instance.register({
        'full_name': _fullNameCtrl.text.trim(),
        'username': _generatedUsername,
        'email': _emailCtrl.text.trim(),
        'password': _regPassCtrl.text,
        'avatar_url': _avatarUrl,
        'gender': _gender,
        'nationality': _nationalityCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'state': _stateCtrl.text.trim(),
        'country': _countryCtrl.text.trim(),
        'mobile_number': _mobileCtrl.text.trim(),
        'postal_code': _postalCtrl.text.trim(),
      });
      widget.onAuthenticated(user);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _showServerSettings() async {
    final ctrl = TextEditingController(text: ApiClient.instance.baseUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend Server URL'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'http://10.0.2.2:8000',
            labelText: 'FastAPI Base URL',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              await ApiClient.instance.setBaseUrl(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/auth-bg.jpg', fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF020617).withValues(alpha: 0.84),
                  const Color(0xFF0F172A).withValues(alpha: 0.68),
                  const Color(0xFF020617).withValues(alpha: 0.90),
                ],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight - 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Top bar
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    gradient: KamrupaTheme.brandGradient,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: KamrupaTheme.fbBlue.withValues(alpha: 0.45),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'K',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 22,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                const Text(
                                  'kamrupa',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 25,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                              ],
                            ),
                            Material(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: _showServerSettings,
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.dns_outlined, color: Colors.white, size: 16),
                                      SizedBox(width: 6),
                                      Text(
                                        'Server',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Hero copy + Card
                        Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                ),
                              ),
                              child: const Text(
                                'ASSAM\'S SOCIAL COMMUNITY',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Where stories, culture,\nand friends connect.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                height: 1.18,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Share moments, watch reels, and grow your community.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 22),
                            Container(
                              constraints: const BoxConstraints(maxWidth: 440),
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.97),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.7),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.34),
                                    blurRadius: 32,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Mode Switcher
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: KamrupaTheme.bgGray,
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _modeTab('Log In', !_isRegister, () {
                                            setState(() {
                                              _isRegister = false;
                                              _error = null;
                                            });
                                          }),
                                        ),
                                        Expanded(
                                          child: _modeTab('Create Account', _isRegister, () {
                                            setState(() {
                                              _isRegister = true;
                                              _step = 1;
                                              _error = null;
                                            });
                                          }),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  if (!_isRegister) ...[
                                    TextField(
                                      controller: _loginUserCtrl,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        labelText: 'Username or Email',
                                        hintText: 'e.g. samarjit',
                                        prefixIcon: Icon(Icons.person_outline_rounded),
                                        filled: true,
                                        fillColor: Color(0xFFF8FAFC),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: _loginPassCtrl,
                                      obscureText: !_showLoginPass,
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (_) => _submitting ? null : _submitLogin(),
                                      decoration: InputDecoration(
                                        labelText: 'Password',
                                        hintText: 'Enter your password',
                                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                                        filled: true,
                                        fillColor: const Color(0xFFF8FAFC),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _showLoginPass
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                          ),
                                          onPressed: () =>
                                              setState(() => _showLoginPass = !_showLoginPass),
                                        ),
                                      ),
                                    ),
                                    if (_error != null) ...[
                                      const SizedBox(height: 12),
                                      _errorBanner(_error!),
                                    ],
                                    const SizedBox(height: 18),
                                    Container(
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [KamrupaTheme.fbBlue, KamrupaTheme.fbBlueDark],
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: KamrupaTheme.fbBlue.withValues(alpha: 0.35),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: FilledButton(
                                        onPressed: _submitting ? null : _submitLogin,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          padding: const EdgeInsets.symmetric(vertical: 15),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        child: _submitting
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2.2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Text(
                                                'Log In to Kamrupa',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 15.5,
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Row(
                                      children: [
                                        const Expanded(child: Divider()),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 10),
                                          child: Text(
                                            'New here?',
                                            style: TextStyle(
                                              color: KamrupaTheme.textSecondary,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ),
                                        const Expanded(child: Divider()),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    OutlinedButton(
                                      onPressed: () => setState(() {
                                        _isRegister = true;
                                        _step = 1;
                                        _error = null;
                                      }),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: KamrupaTheme.fbGreen,
                                        side: const BorderSide(color: KamrupaTheme.fbGreen),
                                        padding: const EdgeInsets.symmetric(vertical: 13),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: const Text(
                                        'Create New Account',
                                        style: TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ] else ...[
                          // 4-step indicator
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _stepTitle(_step),
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE7F3FF),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Step $_step / 4',
                                  style: const TextStyle(
                                    color: KamrupaTheme.fbBlue,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: List.generate(4, (i) {
                              final active = i + 1 <= _step;
                              return Expanded(
                                child: Container(
                                  height: 5,
                                  margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                                  decoration: BoxDecoration(
                                    color: active ? KamrupaTheme.fbBlue : KamrupaTheme.borderGray,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 16),
                          if (_step == 1) _buildStep1(),
                          if (_step == 2) _buildStep2(),
                          if (_step == 3) _buildStep3(),
                          if (_step == 4) _buildStep4(),
                          if (_error != null) ...[
                            const SizedBox(height: 10),
                            _errorBanner(_error!),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              if (_step > 1)
                                OutlinedButton(
                                  onPressed: () => setState(() {
                                    _step--;
                                    _error = null;
                                  }),
                                  child: const Text('Back'),
                                ),
                              const Spacer(),
                              if (_step < 4)
                                FilledButton(
                                  onPressed: _nextStep,
                                  style: FilledButton.styleFrom(backgroundColor: KamrupaTheme.fbBlue),
                                  child: const Text('Next Step'),
                                )
                              else
                                FilledButton(
                                  onPressed: _submitting ? null : _submitRegister,
                                  style: FilledButton.styleFrom(backgroundColor: KamrupaTheme.fbGreen),
                                  child: Text(_submitting ? 'Creating...' : 'Create Account'),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 18, bottom: 4),
                child: Text(
                  'Kamrupa • Built for Assam',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  ),
),
        ],
      ),
    );
  }

  Widget _modeTab(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active ? KamrupaTheme.fbBlue : KamrupaTheme.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _errorBanner(String msg) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFECDD3)),
      ),
      child: Text(msg, style: const TextStyle(color: Color(0xFFBE123C), fontSize: 12.5)),
    );
  }

  String _stepTitle(int s) {
    switch (s) {
      case 1:
        return 'Photo & Name';
      case 2:
        return 'Personal Details';
      case 3:
        return 'Location & Contact';
      default:
        return 'Email & Security';
    }
  }

  Widget _buildStep1() {
    return Column(
      children: [
        GestureDetector(
          onTap: _uploadingAvatar ? null : _pickAvatar,
          child: CircleAvatar(
            radius: 44,
            backgroundColor: KamrupaTheme.bgGray,
            backgroundImage: _localAvatarPath != null ? FileImage(File(_localAvatarPath!)) : null,
            child: _localAvatarPath == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.camera_alt_outlined, color: KamrupaTheme.textSecondary),
                      const SizedBox(height: 2),
                      Text(
                        _uploadingAvatar ? '...' : 'Add photo',
                        style: const TextStyle(fontSize: 11, color: KamrupaTheme.textSecondary),
                      ),
                    ],
                  )
                : null,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _fullNameCtrl,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Full Name', hintText: 'e.g. Samarjit Kashyap'),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: KamrupaTheme.bgGray,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AUTO-GENERATED USERNAME',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: KamrupaTheme.textSecondary),
                    ),
                    Text(
                      '@$_generatedUsername',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: KamrupaTheme.fbBlue),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _salt = _makeSalt()),
                child: const Text('Refresh'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    const genders = ['Male', 'Female', 'Non-binary', 'Prefer not to say'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Gender', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: genders.map((g) {
            final selected = _gender == g;
            return ChoiceChip(
              label: Text(g),
              selected: selected,
              onSelected: (_) => setState(() => _gender = g),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nationalityCtrl,
          decoration: const InputDecoration(labelText: 'Nationality', hintText: 'e.g. Indian'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _cityCtrl,
          decoration: const InputDecoration(labelText: 'City', hintText: 'e.g. Guwahati'),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      children: [
        TextField(
          controller: _stateCtrl,
          decoration: const InputDecoration(labelText: 'State', hintText: 'e.g. Assam'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _countryCtrl,
          decoration: const InputDecoration(labelText: 'Country', hintText: 'e.g. India'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _mobileCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Mobile Number', hintText: '+91 98765 43210'),
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return Column(
      children: [
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email Address', hintText: 'you@example.com'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _postalCtrl,
          decoration: const InputDecoration(labelText: 'Postal Code', hintText: 'e.g. 781001'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regPassCtrl,
          obscureText: !_showRegPass,
          decoration: InputDecoration(
            labelText: 'Password (min 6 chars)',
            suffixIcon: IconButton(
              icon: Icon(_showRegPass ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _showRegPass = !_showRegPass),
            ),
          ),
        ),
      ],
    );
  }
}
