import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PlayerEpisodeButton extends StatelessWidget {
  const PlayerEpisodeButton.previous({
    required this._episodeId,
    this._color,
    this._iconSize,
  }) : _tooltip = PlayerStrings.previousEpisode,
       _icon = Icons.skip_previous,
       super(key: const Key('player_prev_episode_button'));

  const PlayerEpisodeButton.next({
    required this._episodeId,
    this._color,
    this._iconSize,
  }) : _tooltip = PlayerStrings.nextEpisode,
       _icon = Icons.skip_next,
       super(key: const Key('player_next_episode_button'));

  final int? _episodeId;
  final Color? _color;
  final double? _iconSize;
  final String _tooltip;
  final IconData _icon;

  @override
  Widget build(BuildContext context) {
    final episodeId = _episodeId;
    return IconButton(
      tooltip: _tooltip,
      color: _color,
      iconSize: _iconSize,
      onPressed: episodeId == null
          ? null
          : () => context.go(AppRoutes.watchEpisodeLocation(episodeId)),
      icon: Icon(_icon),
    );
  }
}
