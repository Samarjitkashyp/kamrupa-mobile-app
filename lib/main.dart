import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'models/models.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'services/api_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.instance.init();
  runApp(const KamrupaApp());
}

class KamrupaApp extends StatelessWidget {
  const KamrupaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kamrupa',
      debugShowCheckedModeBanner: false,
      theme: KamrupaTheme.lightTheme(),
      home: const _AppGate(),
    );
  }
}

class _AppGate extends StatefulWidget {
  const _AppGate();

  @override
  State<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<_AppGate> {
  UserModel? _user;
  bool _booting = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    if (!ApiClient.instance.hasToken) {
      if (mounted) setState(() => _booting = false);
      return;
    }
    try {
      final me = await ApiClient.instance.getMe();
      if (mounted) {
        setState(() {
          _user = me;
          _booting = false;
        });
      }
    } catch (_) {
      await ApiClient.instance.setToken(null);
      if (mounted) {
        setState(() {
          _user = null;
          _booting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_booting) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_user == null) {
      return AuthScreen(
        onAuthenticated: (u) => setState(() => _user = u),
      );
    }
    return HomeShell(
      initialUser: _user!,
      onLogout: () => setState(() => _user = null),
    );
  }
}
