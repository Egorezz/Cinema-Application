import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_buffering_overlay.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_controls_bar.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_surface.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerPlaybackView extends StatelessWidget {
  const PlayerPlaybackView({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlayerCubit>();
    return ColoredBox(
      color: AppColors.playerBackground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PlayerSurface(viewType: cubit.viewType, viewParams: cubit.viewParams),
          GestureDetector(
            key: const Key('player_video_area'),
            behavior: HitTestBehavior.opaque,
            onTap: cubit.togglePlay,
          ),
          BlocSelector<PlayerCubit, PlayerState, PlaybackSnapshot>(
            selector: (state) => state.playback,
            builder: (context, playback) => Stack(
              fit: StackFit.expand,
              children: [
                if (playback.isBuffering) const PlayerBufferingOverlay(),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: PlayerControlsBar(playback: playback),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
