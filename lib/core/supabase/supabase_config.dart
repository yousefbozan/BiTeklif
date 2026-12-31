import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  // Compatibility for CI/builds that still provide Supabase's legacy anon key.
  static const legacyAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  // Supabase is the live data source. A flag is only set to `false` to go back
  // to the legacy Firestore repository of that module during the ETL.
  static const useSupabaseVehicles =
      bool.fromEnvironment('USE_SUPABASE_VEHICLES', defaultValue: true);
  static const useSupabaseMechanics =
      bool.fromEnvironment('USE_SUPABASE_MECHANICS', defaultValue: true);
  static const useSupabaseServiceRequests =
      bool.fromEnvironment('USE_SUPABASE_SERVICE_REQUESTS', defaultValue: true);
  static const useSupabaseValet =
      bool.fromEnvironment('USE_SUPABASE_VALET', defaultValue: true);

  static String get key =>
      publishableKey.isNotEmpty ? publishableKey : legacyAnonKey;
  static bool get isConfigured => url.isNotEmpty && key.isNotEmpty;

  static SupabaseClient? get client {
    if (!isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      // Supabase.initialize has not completed; the start-up screen reports it.
      return null;
    }
  }

  /// A Turkish description of what is wrong with the build configuration, or
  /// null when the app can start. Values are never included in the message.
  static String? get problem => validate(url: url, key: key);

  static String? validate({required String url, required String key}) {
    final missing = [
      if (url.isEmpty) 'SUPABASE_URL',
      if (key.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
    ];
    if (missing.isNotEmpty) {
      return 'Eksik yapılandırma: ${missing.join(', ')}.';
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return 'SUPABASE_URL geçerli bir adres değil.';
    }
    if (_isSecretKey(key)) {
      return 'SUPABASE_PUBLISHABLE_KEY yerine gizli bir sunucu anahtarı '
          'verilmiş. Uygulamada yalnızca publishable (anon) anahtar kullanılır.';
    }
    return null;
  }

  static bool _isSecretKey(String key) {
    if (key.startsWith('sb_secret_')) return true;
    final parts = key.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      return payload is Map && payload['role'] == 'service_role';
    } catch (_) {
      return false;
    }
  }
}
