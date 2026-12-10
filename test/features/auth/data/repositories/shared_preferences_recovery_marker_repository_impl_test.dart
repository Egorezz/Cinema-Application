import 'package:cinema_app/features/auth/data/repositories/shared_preferences_recovery_marker_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync preferences;
  late SharedPreferencesRecoveryMarkerRepositoryImpl repository;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = SharedPreferencesAsync();
    repository = SharedPreferencesRecoveryMarkerRepositoryImpl(preferences);
  });

  test('TC114: save stores the marker, clear removes it', () async {
    final marker = RecoveryMarker(
      userId: 'u1',
      startedAt: DateTime.utc(2026, 12, 10, 12, 30, 15),
    );

    await repository.save(marker);
    expect(await repository.read(), marker);

    await repository.clear();
    expect(await repository.read(), isNull);
  });

  test('TC114: a stored plain user id is not a marker', () async {
    await preferences.setString('auth.recovering_user_id', 'u1');

    await expectLater(repository.read(), throwsFormatException);
  });
}
