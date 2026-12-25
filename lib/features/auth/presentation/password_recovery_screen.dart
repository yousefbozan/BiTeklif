import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key});

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _passwordAgain = TextEditingController();
  final _authRepository = AuthRepository();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _passwordAgain.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _authRepository.updatePassword(_password.text);
      await _authRepository.signOut();
      if (mounted) context.go('/auth/login');
    } catch (error) {
      if (mounted) {
        setState(() => _error = _authRepository.turkishAuthError(error));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Yeni şifre belirle')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Yeni şifrenizi oluşturun.',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _password,
                obscureText: true,
                validator: (value) => (value ?? '').length < 6
                    ? 'Şifre en az 6 karakter olmalıdır.'
                    : null,
                decoration: const InputDecoration(labelText: 'Yeni şifre'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordAgain,
                obscureText: true,
                validator: (value) => value != _password.text
                    ? 'Şifreler eşleşmiyor.'
                    : null,
                decoration:
                    const InputDecoration(labelText: 'Yeni şifre tekrar'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFDC2626)),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _loading ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Şifreyi güncelle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthCallbackScreen extends StatefulWidget {
  const AuthCallbackScreen({super.key});

  @override
  State<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends State<AuthCallbackScreen> {
  StreamSubscription<AuthState>? _subscription;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final client = SupabaseConfig.client;
    if (client == null) {
      _failed = true;
      return;
    }
    _subscription = client.auth.onAuthStateChange.listen((state) {
      if (state.session != null && mounted) context.go('/');
    }, onError: (Object _) {
      if (mounted) setState(() => _failed = true);
    });
    if (client.auth.currentSession != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/');
      });
    } else {
      Timer(const Duration(seconds: 8), () {
        if (mounted && client.auth.currentSession == null) {
          setState(() => _failed = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: _failed
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Oturum açılamadı. Tekrar giriş yapın.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => context.go('/auth/login'),
                      child: const Text('Giriş ekranına dön'),
                    ),
                  ],
                )
              : const CircularProgressIndicator(),
        ),
      );
}
