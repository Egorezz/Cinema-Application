import 'dart:async';

import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerEpisodePickerButton extends StatelessWidget {
  const PlayerEpisodePickerButton({super.key, this._color});

  final Color? _color;

  @override
  Widget build(BuildContext context) {
    final navigation = context.select<PlayerCubit, EpisodeNavigation>(
      (cubit) => cubit.state.navigation,
    );
    return IconButton(
      key: const Key('player_episodes_button'),
      tooltip: PlayerStrings.episodes,
      color: _color,
      onPressed: switch ((navigation.titleId, navigation.seasonNumber)) {
        (final int titleId, final int seasonNumber) => () => unawaited(
          context.read<EpisodePickerCubit>().open(
            titleId: titleId,
            seasonNumber: seasonNumber,
          ),
        ),
        _ => null,
      },
      icon: const Icon(Icons.video_library_outlined),
    );
  }
}
