import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/player_failure_message.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlayerCubit, PlayerState>(
      builder: (context, state) {
        final isReady = state.status is PlayerReady;
        return Scaffold(
          key: const Key('player_page'),
          backgroundColor: isReady ? AppColors.playerBackground : null,
          body: Stack(
            fit: StackFit.expand,
            children: [
              switch (state.status) {
                PlayerLoading() => const Center(
                  child: CircularProgressIndicator(key: Key('player_loading')),
                ),
                PlayerReady() => PlayerPlaybackView(playback: state.playback),
                PlayerNoSources() => const EmptyView(
                  title: PlayerStrings.noSources,
                ),
                PlayerFailed(:final failure) => FailureView(
                  failure: failure,
                  message: failure.message,
                  onRetry: context.read<PlayerCubit>().load,
                ),
              },
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: PlayerBackButton(
                    color: isReady ? AppColors.onPlayer : null,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
