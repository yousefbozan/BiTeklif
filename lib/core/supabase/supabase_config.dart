import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  // Compatibility for CI/builds that still provide Supabase's legacy anon key.
  static const legacyAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const useSupabaseVehicles =
      bool.fromEnvironment('USE_SUPABASE_VEHICLES', defaultValue: false);
  static const useSupabaseMechanics =
      bool.fromEnvironment('USE_SUPABASE_MECHANICS', defaultValue: false);
  static const useSupabaseServiceRequests =
      bool.fromEnvironment('USE_SUPABASE_SERVICE_REQUESTS', defaultValue: false);
  static const useSupabaseValet =
      bool.fromEnvironment('USE_SUPABASE_VALET', defaultValue: false);
  static String get key => publishableKey.isNotEmpty ? publishableKey : legacyAnonKey;
  static bool get isConfigured => url.isNotEmpty && key.isNotEmpty;
  static SupabaseClient? get client {
    if (!isConfigured) return null;
    return Supabase.instance.client;
  }
}
