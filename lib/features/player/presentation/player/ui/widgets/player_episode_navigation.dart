import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_episode_button.dart';
import 'package:material_ui/material_ui.dart';

class PlayerEpisodeNavigation extends StatelessWidget {
  const PlayerEpisodeNavigation({
    required this._navigation,
    super.key,
    this._color,
  });

  final EpisodeNavigation _navigation;
  final Color? _color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerEpisodeButton.previous(
          episodeId: _navigation.previousId,
          color: _color,
        ),
        PlayerEpisodeButton.next(episodeId: _navigation.nextId, color: _color),
      ],
    );
  }
}
