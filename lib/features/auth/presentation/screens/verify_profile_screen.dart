import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/user_provider.dart';
import 'auth_screen.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});
  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  bool loading = false;
  Future<void> _run(Future<void> Function() action) async {
    setState(() => loading = true);
    try {
      await action();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _check() async {
    await _run(() async {
      if (await ref
              .read(authRepositoryProvider)
              .reloadAndCheckEmailVerification() &&
          mounted)
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (_) => false,
        );
      else if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('El correo aún no aparece verificado.')),
        );
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Verifica tu correo')),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.mark_email_unread_outlined, size: 64),
          const SizedBox(height: 20),
          const Text(
            'Revisa tu bandeja de entrada y spam para verificar tu correo.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: loading
                ? null
                : () => _run(
                    () => ref
                        .read(authRepositoryProvider)
                        .sendEmailVerification(),
                  ),
            child: const Text('Reenviar correo'),
          ),
          TextButton(
            onPressed: loading ? null : _check,
            child: loading
                ? const CircularProgressIndicator()
                : const Text('Ya verifiqué mi correo'),
          ),
          TextButton(
            onPressed: loading
                ? null
                : () => ref.read(authRepositoryProvider).signOut(),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    ),
  );
}
