// Archivo: lib/screens/auth/auth_screen.dart
import 'package:finanzagt/features/auth/presentation/screens/verify_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/layout/main_layout.dart';
import '../providers/user_provider.dart';
import 'setup_profile_screen.dart';
import 'forgot_password_screen.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.initialIsLogin = true});

  final bool initialIsLogin;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  late bool _isLogin;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _isLogin = widget.initialIsLogin;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;

    if (!email.contains('@') || password.length < 6) {
      _message(
        'Ingresa un correo válido y una contraseña de al menos 6 caracteres.',
      );
      return;
    }

    if (!_isLogin && password != _confirmation.text) {
      _message('Las contraseñas no coinciden.');
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      final repo = ref.read(authRepositoryProvider);

      if (_isLogin) {
        await repo.signInWithEmail(email: email, password: password);

        await _finishAuthentication();
      } else if (repo.currentUser?.isAnonymous == true) {
        await repo.linkAnonymousWithEmail(email: email, password: password);

        _open(const VerifyEmailScreen());
      } else {
        await repo.registerWithEmail(email: email, password: password);

        _open(const VerifyEmailScreen());
      }
    } catch (error) {
      if (mounted) {
        _message(error.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _google() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      final repo = ref.read(authRepositoryProvider);

      if (repo.currentUser?.isAnonymous == true) {
        await repo.linkAnonymousWithGoogle();
      } else {
        await repo.signInWithGoogle();
      }

      await _finishAuthentication();
    } catch (error) {
      if (mounted) {
        _message(error.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _finishAuthentication() async {
    final repo = ref.read(authRepositoryProvider);

    if (repo.currentUser?.isAnonymous != true &&
        !(await repo.reloadAndCheckEmailVerification())) {
      _open(const VerifyEmailScreen());
      return;
    }

    final profile = await ref
        .read(userProvider.notifier)
        .refreshCurrentUserProfile();

    if (!mounted) {
      return;
    }

    _open(
      profile?.profileCompleted == true
          ? const MainLayoutScreen()
          : const SetupProfileScreen(),
      replace: true,
    );
  }

  void _open(Widget page, {bool replace = false}) {
    if (!mounted) {
      return;
    }

    final route = MaterialPageRoute(builder: (_) => page);

    if (replace) {
      Navigator.pushAndRemoveUntil(context, route, (_) => false);
    } else {
      Navigator.push(context, route);
    }
  }

  void _message(String text) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isLogin ? 'Iniciar sesión' : 'Crear cuenta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Contraseña',
                border: OutlineInputBorder(),
              ),
            ),
            if (!_isLogin) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _confirmation,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirmar contraseña',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(),
                      )
                    : Text(_isLogin ? 'Entrar' : 'Registrarme'),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _loading ? null : _google,
              icon: const Icon(Icons.login),
              label: const Text('Continuar con Google'),
            ),
            if (_isLogin)
              TextButton(
                onPressed: () {
                  _open(const ForgotPasswordScreen());
                },
                child: const Text('¿Olvidaste tu contraseña?'),
              ),
            TextButton(
              onPressed: _loading
                  ? null
                  : () {
                      setState(() {
                        _isLogin = !_isLogin;
                      });
                    },
              child: Text(_isLogin ? 'Crear una cuenta' : 'Ya tengo cuenta'),
            ),
          ],
        ),
      ),
    );
  }
}
