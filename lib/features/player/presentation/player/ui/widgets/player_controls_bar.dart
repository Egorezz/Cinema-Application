import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/ui/duration_format.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_episode_button.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_seek_bar.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_volume_control.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerControlsBar extends StatelessWidget {
  const PlayerControlsBar({
    required this._playback,
    required this._isFullscreen,
    required this._navigation,
    required this._onScrubStart,
    required this._onScrubEnd,
    super.key,
  });

  static const double _playBlockWidth = 64;
  static const double _playIconSize = 36;
  static const _panelDecoration = BoxDecoration(
    color: AppColors.playerScrim,
    borderRadius: BorderRadius.all(Radius.circular(AppSpacing.radiusS)),
  );

  final PlaybackSnapshot _playback;
  final bool _isFullscreen;
  final EpisodeNavigation _navigation;
  final VoidCallback _onScrubStart;
  final VoidCallback _onScrubEnd;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlayerCubit>();
    final textTheme = Theme.of(context).textTheme;
    final isEpisode = cubit.target is EpisodeTarget;
    return IconTheme(
      key: const Key('player_controls'),
      data: const IconThemeData(color: AppColors.onPlayer),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isEpisode) ...[
                DecoratedBox(
                  decoration: _panelDecoration,
                  child: PlayerEpisodeButton.previous(
                    episodeId: _navigation.previousId,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              SizedBox(
                width: _playBlockWidth,
                child: DecoratedBox(
                  decoration: _panelDecoration,
                  child: IconButton(
                    key: const Key('player_play_button'),
                    tooltip: _playback.isPlaying
                        ? PlayerStrings.pause
                        : PlayerStrings.play,
                    onPressed: cubit.togglePlay,
                    iconSize: _playIconSize,
                    icon: Icon(
                      _playback.isPlaying ? Icons.pause : Icons.play_arrow,
                    ),
                  ),
                ),
              ),
              if (isEpisode) ...[
                const SizedBox(width: AppSpacing.xs),
                DecoratedBox(
                  decoration: _panelDecoration,
                  child: PlayerEpisodeButton.next(
                    episodeId: _navigation.nextId,
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: DecoratedBox(
                  decoration: _panelDecoration,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PlayerSeekBar(
                        position: _playback.position,
                        duration: _playback.duration,
                        bufferedEnd: _playback.bufferedEnd,
                        onSeek: cubit.seek,
                        onScrubStart: _onScrubStart,
                        onScrubEnd: _onScrubEnd,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: AppSpacing.m,
                              ),
                              child: Text(
                                '${_playback.position.playerTime} / '
                                '${_playback.duration.playerTime}',
                                key: const Key('player_time'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onPlayer,
                                ),
                              ),
                            ),
                          ),
                          if (cubit.canControlVolume)
                            PlayerVolumeControl(
                              volume: _playback.volume,
                              isMuted: _playback.isMuted,
                              onToggleMute: cubit.toggleMute,
                              onVolumeChanged: cubit.setVolume,
                            ),
                          if (cubit.canToggleFullscreen)
                            IconButton(
                              key: const Key('player_fullscreen_button'),
                              tooltip: _isFullscreen
                                  ? PlayerStrings.exitFullscreen
                                  : PlayerStrings.fullscreen,
                              onPressed: cubit.toggleFullscreen,
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                _isFullscreen
                                    ? Icons.fullscreen_exit
                                    : Icons.fullscreen,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
