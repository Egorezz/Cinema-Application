import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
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
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.navigation != current.navigation,
      builder: (context, state) {
        final isReady = state.status is PlayerReady;
        final showsNavigation =
            context.read<PlayerCubit>().target is EpisodeTarget &&
            (state.status is PlayerNoSources || state.status is PlayerFailed);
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
                PlayerReady() => const PlayerPlaybackView(),
                PlayerNoSources() => const EmptyView(
                  title: PlayerStrings.noSources,
                ),
                PlayerFailed(:final failure) => FailureView(
                  failure: failure,
                  message: failure.message,
                  onRetry: context.read<PlayerCubit>().load,
                ),
              },
              if (!isReady)
                SafeArea(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const PlayerBackButton(),
                        if (showsNavigation)
                          PlayerEpisodeNavigation(navigation: state.navigation),
                      ],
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
