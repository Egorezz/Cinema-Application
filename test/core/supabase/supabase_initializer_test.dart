import 'package:cinema_app/core/config/env_config.dart';
import 'package:cinema_app/core/supabase/supabase_initializer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC9: fails fast naming both missing keys', () async {
    const config = EnvConfig(supabaseUrl: '', supabaseAnonKey: '');

    await expectLater(
      const SupabaseInitializer().initialize(config),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          allOf(contains('SUPABASE_URL'), contains('SUPABASE_ANON_KEY')),
        ),
      ),
    );
  });
}
