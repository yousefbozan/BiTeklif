import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';

class AuthRepository {
  AuthRepository({SupabaseClient? client}) : _client = client;

  static const redirectUri = 'sanai360://auth-callback/auth/callback';

  final SupabaseClient? _client;

  SupabaseClient get _auth {
    final client = _client ?? SupabaseConfig.client;
    if (client == null) {
      throw StateError('Supabase yapılandırması eksik.');
    }
    return client;
  }

  Stream<AuthState> get authStateChanges => _auth.auth.onAuthStateChange;

  String? get currentUid => _auth.auth.currentUser?.id;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _auth.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
  }) async {
    return _auth.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: redirectUri,
      data: {
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'phone': phone.trim(),
      },
    );
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _auth.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: 'sanai360://auth-callback/auth/update-password',
    );
  }

  Future<void> updatePassword(String password) async {
    await _auth.auth.updateUser(UserAttributes(password: password));
  }

  Future<bool> signInWithGoogle() {
    return _auth.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: redirectUri,
    );
  }

  Future<void> signOut() async {
    await _auth.auth.signOut();
  }

  String turkishAuthError(Object error) {
    if (error is AuthRetryableFetchException) {
      return 'İnternet bağlantınızı kontrol edin.';
    }
    if (error is AuthException) {
      switch (error.code) {
        case 'invalid_credentials':
        case 'invalid_grant':
          return 'E-posta adresi veya şifre hatalı.';
        case 'user_already_exists':
        case 'email_exists':
          return 'Bu e-posta adresi zaten kayıtlı.';
        case 'weak_password':
          return 'Şifre en az 6 karakter olmalıdır.';
        case 'email_not_confirmed':
          return 'Devam etmek için e-posta adresinizi doğrulayın.';
        case 'over_email_send_rate_limit':
        case 'over_request_rate_limit':
          return 'Çok fazla deneme yapıldı. Daha sonra tekrar deneyin.';
        case 'signup_disabled':
          return 'Yeni hesap oluşturma şu anda kullanılamıyor.';
        default:
          return 'İşlem sırasında bir hata oluştu.';
      }
    }
    if (error is StateError) {
      return error.message.toString();
    }
    return 'İşlem sırasında bir hata oluştu.';
  }
}
