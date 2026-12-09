import 'package:cinema_app/core/config/env_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

class SupabaseInitializer {
  const SupabaseInitializer();

  Future<void> initialize(EnvConfig config) async {
    final missing = config.missingKeys;
    if (missing.isNotEmpty) {
      throw StateError(
        'Supabase is not configured: missing ${missing.join(', ')}. '
        'Run with --dart-define-from-file=env/dev.json (see env/example.json).',
      );
    }
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabaseAnonKey,
    );
  }
}
