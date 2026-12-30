import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/core/utils/clock.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/entities/user_role.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/user_role_repository.dart';
import 'package:cinema_app/features/catalog/domain/repositories/home_repository.dart';
import 'package:cinema_app/features/catalog/domain/repositories/titles_repository.dart';
import 'package:cinema_app/features/player/domain/repositories/episode_navigation_repository.dart';
import 'package:cinema_app/features/player/domain/repositories/video_source_repository.dart';
import 'package:cinema_app/features/player/domain/repositories/watch_progress_repository.dart';
import 'package:cinema_app/features/player/domain/services/frame_preview_engine.dart';
import 'package:cinema_app/features/player/domain/services/fullscreen_service.dart';
import 'package:cinema_app/features/player/domain/services/playback_engine.dart';
import 'package:cinema_app/features/subscriptions/domain/repositories/subscription_repository.dart';
import 'package:cinema_app/features/title/domain/repositories/episodes_repository.dart';
import 'package:cinema_app/features/title/domain/repositories/title_details_repository.dart';
import 'package:cinema_app/features/title/domain/repositories/watch_target_repository.dart';
import 'package:cinema_app/features/title/domain/services/link_share_service.dart';
import 'package:get_it/get_it.dart';

import 'fake_auth_repository.dart';
import 'fake_episodes_repository.dart';
import 'fake_home_repository.dart';
import 'fake_link_share_service.dart';
import 'fake_player.dart';
import 'fake_recovery_marker_repository.dart';
import 'fake_subscription_repository.dart';
import 'fake_title_details_repository.dart';
import 'fake_titles_repository.dart';
import 'fake_watch_target_repository.dart';

class FakeAppLocator {
  const FakeAppLocator({
    this._authRepository,
    this._roleRepository,
    this._isAdmin = false,
    this._launchUri,
    this._recoveringUserId,
    this._foreignRecoveringUserId,
    this._homeRepository,
    this._titlesRepository,
    this._titleDetailsRepository,
    this._episodesRepository,
    this._watchTargetRepository,
    this._videoSourceRepository,
    this._playbackEngine,
    this._subscriptionRepository,
  });

  final VideoSourceRepository? _videoSourceRepository;
  final FakePlaybackEngine? _playbackEngine;
  final SubscriptionRepository? _subscriptionRepository;

  final HomeRepository? _homeRepository;
  final TitlesRepository? _titlesRepository;
  final TitleDetailsRepository? _titleDetailsRepository;
  final EpisodesRepository? _episodesRepository;
  final WatchTargetRepository? _watchTargetRepository;

  final AuthRepository? _authRepository;
  final UserRoleRepository? _roleRepository;
  final bool _isAdmin;
  final Uri? _launchUri;
  final String? _recoveringUserId;
  final String? _foreignRecoveringUserId;

  RecoveryMarker? get _initialMarker {
    final startedAt = DateTime.now().toUtc();
    final own = _recoveringUserId;
    if (own != null) {
      return RecoveryMarker(
        userId: own,
        tabId: FakeRecoveryMarkerRepository.defaultTabId,
        startedAt: startedAt,
      );
    }
    final foreign = _foreignRecoveringUserId;
    if (foreign == null) return null;
    return RecoveryMarker(
      userId: foreign,
      tabId: 'other-tab',
      startedAt: startedAt,
    );
  }

  Future<GetIt> create() async {
    final locator = GetIt.asNewInstance()
      ..registerSingleton<AuthRepository>(
        _authRepository ?? FakeAuthRepository(),
      )
      ..registerSingleton<UserRoleRepository>(
        _roleRepository ??
            FakeUserRoleRepository(
              role: _isAdmin ? UserRole.admin : UserRole.user,
            ),
      )
      ..registerSingleton<RecoveryMarkerRepository>(
        FakeRecoveryMarkerRepository(initial: _initialMarker),
      )
      ..registerSingleton<Clock>(const Clock())
      ..registerSingleton<HomeRepository>(
        _homeRepository ?? FakeHomeRepository(),
      )
      ..registerSingleton<TitlesRepository>(
        _titlesRepository ?? FakeTitlesRepository(),
      )
      ..registerSingleton<TitleDetailsRepository>(
        _titleDetailsRepository ?? FakeTitleDetailsRepository(),
      )
      ..registerSingleton<EpisodesRepository>(
        _episodesRepository ?? FakeEpisodesRepository(),
      )
      ..registerSingleton<WatchTargetRepository>(
        _watchTargetRepository ?? FakeWatchTargetRepository(),
      )
      ..registerSingleton<VideoSourceRepository>(
        _videoSourceRepository ?? FakeVideoSourceRepository(),
      )
      ..registerSingleton<EpisodeNavigationRepository>(
        FakeEpisodeNavigationRepository(),
      )
      ..registerSingleton<WatchProgressRepository>(
        FakeWatchProgressRepository(),
      )
      ..registerSingleton<SubscriptionRepository>(
        _subscriptionRepository ?? FakeSubscriptionRepository(),
      )
      ..registerFactory<PlaybackEngine>(
        () => _playbackEngine ?? FakePlaybackEngine(),
      )
      ..registerFactory<FramePreviewEngine>(FakeFramePreviewEngine.new)
      ..registerFactory<FullscreenService>(FakeFullscreenService.new)
      ..registerLazySingleton<LinkShareService>(FakeLinkShareService.new);
    final dependencies = AppDependencies(locator)
      ..registerFeatures(
        launchUri: _launchUri ?? Uri.parse('http://localhost:3000/'),
      );
    await dependencies.start();
    return locator;
  }
}
