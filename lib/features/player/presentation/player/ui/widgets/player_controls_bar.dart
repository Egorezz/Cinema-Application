import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/ui/duration_format.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_seek_bar.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_volume_control.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerControlsBar extends StatelessWidget {
  const PlayerControlsBar({required this._playback, super.key});

  final PlaybackSnapshot _playback;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlayerCubit>();
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      key: const Key('player_controls'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [AppColors.playerScrim, AppColors.playerScrimClear],
        ),
      ),
      child: IconTheme(
        data: const IconThemeData(color: AppColors.onPlayer),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s,
            AppSpacing.xl,
            AppSpacing.s,
            AppSpacing.s,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerSeekBar(
                position: _playback.position,
                duration: _playback.duration,
                bufferedEnd: _playback.bufferedEnd,
                onSeek: cubit.seek,
              ),
              Row(
                children: [
                  IconButton(
                    key: const Key('player_play_button'),
                    tooltip: _playback.isPlaying
                        ? PlayerStrings.pause
                        : PlayerStrings.play,
                    onPressed: cubit.togglePlay,
                    icon: Icon(
                      _playback.isPlaying ? Icons.pause : Icons.play_arrow,
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: cubit.canControlVolume
                          ? PlayerVolumeControl(
                              volume: _playback.volume,
                              isMuted: _playback.isMuted,
                              onToggleMute: cubit.toggleMute,
                              onVolumeChanged: cubit.setVolume,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s,
                    ),
                    child: Text(
                      '${_playback.position.playerTime} / '
                      '${_playback.duration.playerTime}',
                      key: const Key('player_time'),
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onPlayer,
                      ),
                    ),
                  ),
                  if (cubit.canEnterNativeFullscreen)
                    IconButton(
                      key: const Key('player_fullscreen_button'),
                      tooltip: PlayerStrings.fullscreen,
                      onPressed: cubit.enterNativeFullscreen,
                      icon: const Icon(Icons.fullscreen),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
