import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_session.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_cubit.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/title/domain/services/link_share_service.dart';
import 'package:cinema_app/features/title/domain/usecases/get_season_episodes.dart';
import 'package:cinema_app/features/title/domain/usecases/get_title_details.dart';
import 'package:cinema_app/features/title/domain/usecases/get_watch_target.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_app_locator.dart';
import '../helpers/fake_auth_repository.dart';

void main() {
  test('TC15: registerFeatures wires all auth cubits as factories', () async {
    final locator = await const FakeAppLocator().create();
    addTearDown(locator.reset);

    final cubits = [
      locator<AuthCubit>(),
      locator<LoginCubit>(),
      locator<RegisterCubit>(),
      locator<ForgotPasswordCubit>(),
      locator<ResetPasswordCubit>(),
    ];
    final first = locator<AuthCubit>();
    final second = locator<AuthCubit>();

    expect(identical(first, second), isFalse);

    for (final cubit in [...cubits, first, second]) {
      await cubit.close();
    }
  });

  test('TC21: registerFeatures builds a new PlayerCubit per target', () async {
    final locator = await const FakeAppLocator().create();
    addTearDown(locator.reset);

    final first = locator<PlayerCubit>(param1: const EpisodeTarget(1));
    final second = locator<PlayerCubit>(param1: const EpisodeTarget(1));

    expect(identical(first, second), isFalse);

    await first.close();
    await second.close();
  });

  test('5.2-TC23: registerFeatures builds a new TitleCubit per title id and '
      'resolves GetTitleDetails', () async {
    final locator = await const FakeAppLocator().create();
    addTearDown(locator.reset);

    final first = locator<TitleCubit>(param1: 1);
    final second = locator<TitleCubit>(param1: 1);

    expect(identical(first, second), isFalse);
    expect(locator<GetTitleDetails>(), isA<GetTitleDetails>());

    await first.close();
    await second.close();
  });

  test('5.4: registerFeatures builds a new EpisodesCubit per (title, season) '
      'and resolves GetSeasonEpisodes', () async {
    final locator = await const FakeAppLocator().create();
    addTearDown(locator.reset);

    final first = locator<EpisodesCubit>(param1: 1, param2: 2);
    final second = locator<EpisodesCubit>(param1: 1, param2: 2);

    expect(identical(first, second), isFalse);
    expect(locator<GetSeasonEpisodes>(), isA<GetSeasonEpisodes>());

    await first.close();
    await second.close();
  });

  test('5.5: registerFeatures builds a new WatchButtonCubit per (title, type) '
      'and resolves GetWatchTarget', () async {
    final locator = await const FakeAppLocator().create();
    addTearDown(locator.reset);

    final first = locator<WatchButtonCubit>(
      param1: 1,
      param2: TitleType.series,
    );
    final second = locator<WatchButtonCubit>(
      param1: 1,
      param2: TitleType.series,
    );

    expect(identical(first, second), isFalse);
    expect(locator<GetWatchTarget>(), isA<GetWatchTarget>());

    await first.close();
    await second.close();
  });

  test('5.6-TC11: registerFeatures builds a new TitleShareCubit per call and '
      'resolves LinkShareService', () async {
    final locator = await const FakeAppLocator().create();
    addTearDown(locator.reset);

    final first = locator<TitleShareCubit>();
    final second = locator<TitleShareCubit>();

    expect(identical(first, second), isFalse);
    expect(locator<LinkShareService>(), isA<LinkShareService>());

    await first.close();
    await second.close();
  });

  test('TC85: one SessionRepository feeds GetCurrentSession and '
      'WatchSession', () async {
    const user = AuthUser(id: 'u1', email: 'user@cinema.local');
    final auth = FakeAuthRepository();
    final locator = await FakeAppLocator(authRepository: auth).create();
    addTearDown(locator.reset);

    expect(
      identical(locator<SessionRepository>(), locator<SessionRepository>()),
      isTrue,
    );
    const expected = UserSession.signedIn(user, access: UserAccess.none());
    final published = expectLater(locator<WatchSession>()(), emits(expected));

    auth.emit(user);
    await published;

    expect(locator<GetCurrentSession>()(), expected);
  });
}
