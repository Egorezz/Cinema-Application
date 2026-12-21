import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PlayerBackButton extends StatelessWidget {
  const PlayerBackButton({super.key, this._color});

  final Color? _color;

  void _back(BuildContext context) {
    final cubit = context.read<PlayerCubit>();
    final navigation = cubit.state.navigation;
    final location = switch (cubit.target) {
      MovieTarget(:final titleId) => AppRoutes.titleLocation(titleId),
      EpisodeTarget() when navigation.titleId != null =>
        AppRoutes.titleLocation(
          navigation.titleId!,
          season: navigation.seasonNumber,
        ),
      EpisodeTarget() => AppRoutes.home,
    };
    context.go(location);
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('player_back_button'),
      tooltip: PlayerStrings.back,
      color: _color,
      onPressed: () => _back(context),
      icon: const Icon(Icons.arrow_back),
    );
  }
}
