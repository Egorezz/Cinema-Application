import 'dart:math';

import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_episode_picker_tile.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PlayerEpisodePickerList extends StatefulWidget {
  const PlayerEpisodePickerList({
    required this._episodes,
    required this._currentEpisodeId,
    required this._viewportHeight,
    super.key,
  });

  final List<Episode> _episodes;
  final int _currentEpisodeId;
  final double _viewportHeight;

  @override
  State<PlayerEpisodePickerList> createState() =>
      _PlayerEpisodePickerListState();
}

class _PlayerEpisodePickerListState extends State<PlayerEpisodePickerList> {
  static const double _tileHeight = 88;

  late final ScrollController _controller = ScrollController(
    initialScrollOffset: _currentEpisodeOffset,
  );

  double get _itemExtent => MediaQuery.textScalerOf(context).scale(_tileHeight);

  double get _currentEpisodeOffset {
    final index = widget._episodes.indexWhere(
      (episode) => episode.id == widget._currentEpisodeId,
    );
    if (index < 0) return 0;
    final maxOffset =
        widget._episodes.length * _itemExtent - widget._viewportHeight;
    return min(index * _itemExtent, max(0, maxOffset));
  }

  void _choose(int episodeId) {
    context.read<EpisodePickerCubit>().dismiss();
    if (episodeId == widget._currentEpisodeId) return;
    context.go(AppRoutes.watchEpisodeLocation(episodeId));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: _controller,
      padding: EdgeInsets.zero,
      itemExtent: _itemExtent,
      itemCount: widget._episodes.length,
      itemBuilder: (context, index) {
        final episode = widget._episodes[index];
        final isCurrent = episode.id == widget._currentEpisodeId;
        return PlayerEpisodePickerTile(
          key: Key('episode_picker_item_${episode.id}'),
          episode: episode,
          isCurrent: isCurrent,
          onTap: episode.isAired || isCurrent
              ? () => _choose(episode.id)
              : null,
        );
      },
    );
  }
}
