import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/utils/clock.dart';
import 'package:cinema_app/features/auth/data/repositories/recovery_marker_repository_impl.dart';
import 'package:cinema_app/features/auth/data/repositories/session_repository_impl.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_auth_repository_impl.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_user_role_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_launch.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/user_role_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/acknowledge_recovery_moved_away.dart';
import 'package:cinema_app/features/auth/domain/usecases/cancel_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/claim_recovery_launch.dart';
import 'package:cinema_app/features/auth/domain/usecases/finish_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_recovery_moved_away_pending.dart';
import 'package:cinema_app/features/auth/domain/usecases/resolve_user_access.dart';
import 'package:cinema_app/features/auth/domain/usecases/send_password_reset.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_in.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_out.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_up.dart';
import 'package:cinema_app/features/auth/domain/usecases/update_password.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_recovery_moved_away.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_session.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_cubit.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/catalog/data/repositories/supabase_home_repository_impl.dart';
import 'package:cinema_app/features/catalog/data/repositories/supabase_titles_repository_impl.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/repositories/home_repository.dart';
import 'package:cinema_app/features/catalog/domain/repositories/titles_repository.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_catalog_genres.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_continue_watching.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_new_episodes.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_popular_titles.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_titles_page.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_cubit.dart';
import 'package:cinema_app/features/player/data/engine/frame_preview_engine_impl.dart';
import 'package:cinema_app/features/player/data/engine/playback_engine_impl.dart';
import 'package:cinema_app/features/player/data/fullscreen/fullscreen_service_impl.dart';
import 'package:cinema_app/features/player/data/repositories/supabase_episode_navigation_repository_impl.dart';
import 'package:cinema_app/features/player/data/repositories/supabase_video_source_repository_impl.dart';
import 'package:cinema_app/features/player/data/repositories/supabase_watch_progress_repository_impl.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/repositories/episode_navigation_repository.dart';
import 'package:cinema_app/features/player/domain/repositories/video_source_repository.dart';
import 'package:cinema_app/features/player/domain/repositories/watch_progress_repository.dart';
import 'package:cinema_app/features/player/domain/services/frame_preview_engine.dart';
import 'package:cinema_app/features/player/domain/services/fullscreen_service.dart';
import 'package:cinema_app/features/player/domain/services/playback_engine.dart';
import 'package:cinema_app/features/player/domain/usecases/get_episode_navigation.dart';
import 'package:cinema_app/features/player/domain/usecases/get_video_sources.dart';
import 'package:cinema_app/features/player/domain/usecases/get_watch_progress.dart';
import 'package:cinema_app/features/player/domain/usecases/save_watch_progress.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_cubit.dart';
import 'package:cinema_app/features/subscriptions/data/repositories/supabase_subscription_repository_impl.dart';
import 'package:cinema_app/features/subscriptions/domain/repositories/subscription_repository.dart';
import 'package:cinema_app/features/subscriptions/domain/usecases/get_subscription_status.dart';
import 'package:cinema_app/features/subscriptions/domain/usecases/subscribe_to_series.dart';
import 'package:cinema_app/features/subscriptions/domain/usecases/unsubscribe_from_series.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_cubit.dart';
import 'package:cinema_app/features/title/data/mappers/episode_mapper.dart';
import 'package:cinema_app/features/title/data/mappers/watch_target_mapper.dart';
import 'package:cinema_app/features/title/data/repositories/supabase_episodes_repository_impl.dart';
import 'package:cinema_app/features/title/data/repositories/supabase_title_details_repository_impl.dart';
import 'package:cinema_app/features/title/data/repositories/supabase_watch_target_repository_impl.dart';
import 'package:cinema_app/features/title/data/share/link_share_service_impl.dart';
import 'package:cinema_app/features/title/domain/repositories/episodes_repository.dart';
import 'package:cinema_app/features/title/domain/repositories/title_details_repository.dart';
import 'package:cinema_app/features/title/domain/repositories/watch_target_repository.dart';
import 'package:cinema_app/features/title/domain/services/link_share_service.dart';
import 'package:cinema_app/features/title/domain/usecases/get_episode_season.dart';
import 'package:cinema_app/features/title/domain/usecases/get_season_episodes.dart';
import 'package:cinema_app/features/title/domain/usecases/get_title_details.dart';
import 'package:cinema_app/features/title/domain/usecases/get_watch_target.dart';
import 'package:cinema_app/features/title/domain/usecases/share_link.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

class AppDependencies {
  const AppDependencies(this._locator);

  final GetIt _locator;

  void registerBackend(SupabaseClient client) {
    _locator
      ..registerSingleton<AuthRepository>(
        SupabaseAuthRepositoryImpl(
          client.auth,
          passwordResetRedirectUrl: Uri.base
              .resolve(AppRoutes.resetPassword)
              .toString(),
        ),
      )
      ..registerSingleton<UserRoleRepository>(
        SupabaseUserRoleRepositoryImpl(client),
      )
      ..registerSingleton<HomeRepository>(SupabaseHomeRepositoryImpl(client))
      ..registerSingleton<TitlesRepository>(
        SupabaseTitlesRepositoryImpl(client),
      )
      ..registerSingleton<TitleDetailsRepository>(
        SupabaseTitleDetailsRepositoryImpl(client),
      )
      ..registerSingleton<EpisodesRepository>(
        SupabaseEpisodesRepositoryImpl(
          client,
          mapper: const EpisodeMapper(clock: Clock()),
        ),
      )
      ..registerSingleton<WatchTargetRepository>(
        SupabaseWatchTargetRepositoryImpl(
          client,
          mapper: const WatchTargetMapper(clock: Clock()),
        ),
      )
      ..registerSingleton<VideoSourceRepository>(
        SupabaseVideoSourceRepositoryImpl(client),
      )
      ..registerSingleton<EpisodeNavigationRepository>(
        SupabaseEpisodeNavigationRepositoryImpl(client),
      )
      ..registerSingleton<WatchProgressRepository>(
        SupabaseWatchProgressRepositoryImpl(client),
      )
      ..registerSingleton<SubscriptionRepository>(
        SupabaseSubscriptionRepositoryImpl(client),
      );
  }

  void registerPlatform() {
    _locator
      ..registerSingleton<RecoveryMarkerRepository>(
        PlatformRecoveryMarkerRepositoryImpl(),
      )
      ..registerSingleton<Clock>(const Clock())
      ..registerFactory<PlaybackEngine>(PlatformPlaybackEngineImpl.new)
      ..registerFactory<FramePreviewEngine>(PlatformFramePreviewEngineImpl.new)
      ..registerFactory<FullscreenService>(PlatformFullscreenServiceImpl.new)
      ..registerLazySingleton<LinkShareService>(
        PlatformLinkShareServiceImpl.new,
      );
  }

  Future<void> claimRecoveryLaunch({required Uri launchUri}) =>
      ClaimRecoveryLaunch(
        markers: _locator<RecoveryMarkerRepository>(),
        launch: RecoveryLaunch(launchUri),
        clock: _locator<Clock>(),
      )();

  void registerFeatures({required Uri launchUri}) {
    _registerAuthUseCases(launchUri);
    _registerSession();
    _registerAuthCubits();
    _registerCatalog();
    _registerTitle();
    _registerPlayer();
    _registerSubscriptions();
  }

  Future<void> start() => _locator<SessionRepository>().restore();

  void _registerAuthUseCases(Uri launchUri) {
    _locator
      ..registerLazySingleton(
        () => ResolveUserAccess(repository: _locator<UserRoleRepository>()),
      )
      ..registerLazySingleton(
        () => WatchPasswordRecovery(
          repository: _locator<AuthRepository>(),
          launch: RecoveryLaunch(launchUri),
        ),
      )
      ..registerLazySingleton(
        () => SignIn(
          repository: _locator<AuthRepository>(),
          session: _locator<SessionRepository>(),
        ),
      )
      ..registerLazySingleton(
        () => SignUp(
          repository: _locator<AuthRepository>(),
          session: _locator<SessionRepository>(),
        ),
      )
      ..registerLazySingleton(
        () => SignOut(repository: _locator<AuthRepository>()),
      )
      ..registerLazySingleton(
        () => SendPasswordReset(repository: _locator<AuthRepository>()),
      )
      ..registerLazySingleton(
        () => UpdatePassword(repository: _locator<AuthRepository>()),
      );
  }

  void _registerSession() {
    final session = SessionRepositoryImpl(
      authRepository: _locator<AuthRepository>(),
      resolveUserAccess: _locator<ResolveUserAccess>(),
      watchPasswordRecovery: _locator<WatchPasswordRecovery>(),
      recoveryMarker: _locator<RecoveryMarkerRepository>(),
      clock: _locator<Clock>(),
    );
    _locator
      ..registerSingleton<SessionRepository>(
        session,
        dispose: (_) => session.dispose(),
      )
      ..registerLazySingleton(
        () => GetCurrentSession(repository: _locator<SessionRepository>()),
      )
      ..registerLazySingleton(
        () => WatchSession(repository: _locator<SessionRepository>()),
      )
      ..registerLazySingleton(
        () => FinishPasswordRecovery(repository: _locator<SessionRepository>()),
      )
      ..registerLazySingleton(
        () => CancelPasswordRecovery(session: _locator<SessionRepository>()),
      )
      ..registerLazySingleton(
        () => WatchRecoveryMovedAway(repository: _locator<SessionRepository>()),
      )
      ..registerLazySingleton(
        () => GetRecoveryMovedAwayPending(
          repository: _locator<SessionRepository>(),
        ),
      )
      ..registerLazySingleton(
        () => AcknowledgeRecoveryMovedAway(
          repository: _locator<SessionRepository>(),
        ),
      );
  }

  void _registerAuthCubits() {
    _locator
      ..registerFactory(
        () => AuthCubit(
          getCurrentSession: _locator<GetCurrentSession>(),
          watchSession: _locator<WatchSession>(),
          finishPasswordRecovery: _locator<FinishPasswordRecovery>(),
          cancelPasswordRecovery: _locator<CancelPasswordRecovery>(),
          watchRecoveryMovedAway: _locator<WatchRecoveryMovedAway>(),
          signOut: _locator<SignOut>(),
          getRecoveryMovedAwayPending: _locator<GetRecoveryMovedAwayPending>(),
          acknowledgeRecoveryMovedAway:
              _locator<AcknowledgeRecoveryMovedAway>(),
        ),
      )
      ..registerFactory(() => LoginCubit(signIn: _locator<SignIn>()))
      ..registerFactory(() => RegisterCubit(signUp: _locator<SignUp>()))
      ..registerFactory(
        () => ForgotPasswordCubit(
          sendPasswordReset: _locator<SendPasswordReset>(),
        ),
      )
      ..registerFactory(
        () => ResetPasswordCubit(updatePassword: _locator<UpdatePassword>()),
      );
  }

  void _registerCatalog() {
    _locator
      ..registerLazySingleton(
        () => GetContinueWatching(repository: _locator<HomeRepository>()),
      )
      ..registerLazySingleton(
        () => GetNewEpisodes(repository: _locator<HomeRepository>()),
      )
      ..registerLazySingleton(
        () => GetPopularTitles(repository: _locator<HomeRepository>()),
      )
      ..registerLazySingleton(
        () => GetCatalogGenres(repository: _locator<HomeRepository>()),
      )
      ..registerFactory(
        () => HomeCubit(
          getContinueWatching: _locator<GetContinueWatching>(),
          getNewEpisodes: _locator<GetNewEpisodes>(),
          getPopularTitles: _locator<GetPopularTitles>(),
          getCatalogGenres: _locator<GetCatalogGenres>(),
        ),
      )
      ..registerLazySingleton(
        () => GetTitlesPage(repository: _locator<TitlesRepository>()),
      )
      ..registerFactory(
        () => TitlesCubit(getTitlesPage: _locator<GetTitlesPage>()),
      );
  }

  void _registerTitle() {
    _locator
      ..registerLazySingleton(
        () => GetTitleDetails(repository: _locator<TitleDetailsRepository>()),
      )
      ..registerFactoryParam<TitleCubit, int, void>(
        (titleId, _) => TitleCubit(
          titleId: titleId,
          getTitleDetails: _locator<GetTitleDetails>(),
        ),
      )
      ..registerLazySingleton(
        () => GetSeasonEpisodes(repository: _locator<EpisodesRepository>()),
      )
      ..registerLazySingleton(
        () => GetEpisodeSeason(repository: _locator<EpisodesRepository>()),
      )
      ..registerFactoryParam<EpisodesCubit, int, int>(
        (titleId, seasonNumber) => EpisodesCubit(
          titleId: titleId,
          seasonNumber: seasonNumber,
          getSeasonEpisodes: _locator<GetSeasonEpisodes>(),
        ),
      )
      ..registerLazySingleton(
        () => GetWatchTarget(repository: _locator<WatchTargetRepository>()),
      )
      ..registerFactoryParam<WatchButtonCubit, int, TitleType>(
        (titleId, type) => WatchButtonCubit(
          titleId: titleId,
          type: type,
          getWatchTarget: _locator<GetWatchTarget>(),
        ),
      )
      ..registerLazySingleton(
        () => ShareLink(service: _locator<LinkShareService>()),
      )
      ..registerFactory(
        () => TitleShareCubit(shareLink: _locator<ShareLink>()),
      );
  }

  void _registerPlayer() {
    _locator
      ..registerLazySingleton(
        () => GetVideoSources(repository: _locator<VideoSourceRepository>()),
      )
      ..registerLazySingleton(
        () => GetEpisodeNavigation(
          repository: _locator<EpisodeNavigationRepository>(),
          getEpisodeSeason: _locator<GetEpisodeSeason>(),
        ),
      )
      ..registerFactory(
        () => EpisodePickerCubit(
          getTitleDetails: _locator<GetTitleDetails>(),
          getSeasonEpisodes: _locator<GetSeasonEpisodes>(),
        ),
      )
      ..registerLazySingleton(
        () => GetWatchProgress(repository: _locator<WatchProgressRepository>()),
      )
      ..registerLazySingleton(
        () =>
            SaveWatchProgress(repository: _locator<WatchProgressRepository>()),
      )
      ..registerFactory(
        () => SeekPreviewCubit(engine: _locator<FramePreviewEngine>()),
      )
      ..registerFactoryParam<PlayerCubit, PlayerTarget, void>(
        (target, _) => PlayerCubit(
          target: target,
          getVideoSources: _locator<GetVideoSources>(),
          getEpisodeNavigation: _locator<GetEpisodeNavigation>(),
          getWatchProgress: _locator<GetWatchProgress>(),
          saveWatchProgress: _locator<SaveWatchProgress>(),
          engine: _locator<PlaybackEngine>(),
          fullscreen: _locator<FullscreenService>(),
        ),
      );
  }

  void _registerSubscriptions() {
    _locator
      ..registerLazySingleton(
        () => GetSubscriptionStatus(
          repository: _locator<SubscriptionRepository>(),
        ),
      )
      ..registerLazySingleton(
        () => SubscribeToSeries(repository: _locator<SubscriptionRepository>()),
      )
      ..registerLazySingleton(
        () => UnsubscribeFromSeries(
          repository: _locator<SubscriptionRepository>(),
        ),
      )
      ..registerFactoryParam<SubscriptionCubit, int, void>(
        (titleId, _) => SubscriptionCubit(
          titleId: titleId,
          getSubscriptionStatus: _locator<GetSubscriptionStatus>(),
          subscribe: _locator<SubscribeToSeries>(),
          unsubscribe: _locator<UnsubscribeFromSeries>(),
        ),
      );
  }
}
