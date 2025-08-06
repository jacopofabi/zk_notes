import 'dart:async';
import 'package:flutter/material.dart';
import 'package:zk_notes/pages/auth_page.dart';
import 'package:zk_notes/services/secure_storage.dart';

mixin AutoLogoutMixin<T extends StatefulWidget> on State<T>, WidgetsBindingObserver {
  DateTime? _pausedAt;
  Timer? _logoutTimer;
  Duration _timeoutDuration = const Duration(minutes: 1); // default

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTimeoutDuration();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _logoutTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTimeoutDuration() async {
    final savedDuration = await SecureStorage.getSessionTimeout();
    setState(() {
      _timeoutDuration = Duration(seconds: savedDuration);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();

      _logoutTimer?.cancel();
      _logoutTimer = Timer(_timeoutDuration, _showSessionExpiredDialog);
    } else if (state == AppLifecycleState.resumed) {
      if (_pausedAt != null &&
          DateTime.now().difference(_pausedAt!) >= _timeoutDuration) {
        _showSessionExpiredDialog();
      } else {
        _logoutTimer?.cancel();
      }
    }
  }

  void _showSessionExpiredDialog() {
    Future.microtask(() {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Sessione scaduta'),
          content: const Text(
            'Per motivi di sicurezza, è necessario effettuare nuovamente l\'accesso.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _handleLogout();
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    });
  }

  void _handleLogout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthPage()),
      (route) => false,
    );
  }
}
