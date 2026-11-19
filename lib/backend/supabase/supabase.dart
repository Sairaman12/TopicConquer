import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

export 'database/database.dart';

String _kSupabaseUrl = 'https://bwpzjfrpelatgggmylhx.supabase.co';
String _kSupabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ3cHpqZnJwZWxhdGdnZ215bGh4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzE1MTU5OTgsImV4cCI6MjA4NzA5MTk5OH0.XmarYw5xRsoGE3d_7HKduDJUdP83YChWSHh1vZ6ZoTQ';

/// Expose the anon key for internal calls that need to satisfy Edge Function
/// JWT verification (e.g., functions configured as "Verify JWT with legacy secret").
///
/// NOTE: This is already shipped inside the app (same as Supabase.initialize anonKey).
String get supabaseAnonKey => _kSupabaseAnonKey;

class SupaFlow {
  SupaFlow._();

  static SupaFlow? _instance;
  static SupaFlow get instance => _instance ??= SupaFlow._();

  final _supabase = Supabase.instance.client;
  static SupabaseClient get client => instance._supabase;

  static Future initialize() => Supabase.initialize(
        url: _kSupabaseUrl,
        headers: {
          'X-Client-Info': 'flutterflow',
        },
        anonKey: _kSupabaseAnonKey,
        debug: false,
        authOptions:
            // PKCE is the recommended flow for mobile.
            FlutterAuthClientOptions(authFlowType: AuthFlowType.pkce),
      );
}
