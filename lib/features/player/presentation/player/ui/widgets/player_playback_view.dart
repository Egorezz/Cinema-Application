import 'dart:async';

import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_buffering_overlay.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_center_controls.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_controls_bar.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_seek_hint.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_surface.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_video_gestures.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/seek_direction.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerPlaybackView extends StatefulWidget {
  const PlayerPlaybackView({super.key});

  @override
  State<PlayerPlaybackView> createState() => _PlayerPlaybackViewState();
}

class _PlayerPlaybackViewState extends State<PlayerPlaybackView> {
  static const _hintDuration = Duration(milliseconds: 800);

  SeekDirection? _hint;
  Timer? _hintTimer;
  bool _centerControlsVisible = true;

  void _toggleCenterControls() {
    setState(() => _centerControlsVisible = !_centerControlsVisible);
  }

  void _seek(SeekDirection direction) {
    final cubit = context.read<PlayerCubit>();
    if (cubit.state.playback.duration <= Duration.zero) return;
    switch (direction) {
      case SeekDirection.backward:
        cubit.seekBackward();
      case SeekDirection.forward:
        cubit.seekForward();
    }
    _hintTimer?.cancel();
    _hintTimer = Timer(_hintDuration, () {
      if (mounted) setState(() => _hint = null);
    });
    setState(() => _hint = direction);
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlayerCubit>();
    final hint = _hint;
    return ColoredBox(
      color: AppColors.playerBackground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PlayerSurface(viewType: cubit.viewType, viewParams: cubit.viewParams),
          PlayerVideoGestures(
            onTouchTap: _toggleCenterControls,
            onPointerTap: cubit.togglePlay,
            onDoubleTap: _seek,
          ),
          if (hint != null) PlayerSeekHint(direction: hint),
          BlocSelector<PlayerCubit, PlayerState, (PlaybackSnapshot, bool)>(
            selector: (state) => (state.playback, state.isFullscreen),
            builder: (context, selected) {
              final (playback, isFullscreen) = selected;
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (_centerControlsVisible)
                    PlayerCenterControls(
                      isPlaying: playback.isPlaying,
                      onTogglePlay: cubit.togglePlay,
                      onSeekBackward: () => _seek(SeekDirection.backward),
                      onSeekForward: () => _seek(SeekDirection.forward),
                    ),
                  if (playback.isBuffering) const PlayerBufferingOverlay(),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: PlayerControlsBar(
                      playback: playback,
                      isFullscreen: isFullscreen,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
