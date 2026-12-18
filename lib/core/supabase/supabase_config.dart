import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const projectRef = 'kltqbpinvkmxxexvzbhr';
  // Compatibility for CI/builds that still provide Supabase's legacy anon key.
  static const legacyAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static String get key => publishableKey.isNotEmpty ? publishableKey : legacyAnonKey;
  static bool get isConfigured => url.isNotEmpty && key.isNotEmpty;
  static SupabaseClient? get client {
    if (!isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }
}
