import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/tmdb_image_url.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_episode_badge.dart';
import 'package:material_ui/material_ui.dart';

class TitleEpisodeCard extends StatelessWidget {
  const TitleEpisodeCard({required this._episode, super.key, this._onTap});

  static const double textBlockHeight = 56;
  static const double dimmedOpacity = 0.5;
  static const double imageAspectRatio = 16 / 9;

  static double textBlockHeightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(textBlockHeight);

  final Episode _episode;
  final VoidCallback? _onTap;

  bool get _isFinished => _episode.progress?.isFinished ?? false;

  double get _contentOpacity =>
      _isFinished || !_episode.isAired ? dimmedOpacity : 1;

  String get _title => switch (_episode.name) {
    final name? => TitleStrings.episodeName(_episode.episodeNumber, name),
    null => TitleStrings.episodeFallbackName(_episode.episodeNumber),
  };

  String get _meta => TitleStrings.episodeMeta([
    if (_episode.runtimeMinutes case final minutes?)
      TitleStrings.runtime(minutes),
    if (_episode.airDate case final date? when _episode.isAired)
      TitleStrings.airDate(date),
  ]);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final id = _episode.id;
    final progress = _episode.progress;
    final card = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: _onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusM),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: imageAspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusM),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Opacity(
                      opacity: _contentOpacity,
                      child: TmdbImage(
                        path: _episode.imagePath,
                        kind: TmdbImageKind.still,
                      ),
                    ),
                    if (progress != null &&
                        !progress.isFinished &&
                        progress.positionSec > 0)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: LinearProgressIndicator(
                          key: Key('episode_progress_$id'),
                          value: progress.fraction,
                          color: AppColors.accent,
                          backgroundColor: AppColors.playerScrim,
                        ),
                      ),
                    if (!_episode.isAired)
                      Positioned(
                        top: AppSpacing.s,
                        left: AppSpacing.s,
                        child: TitleEpisodeBadge.info(
                          key: Key('episode_unaired_$id'),
                          label: switch (_episode.airDate) {
                            final date? => TitleStrings.releasesOn(
                              date,
                              withYear: !_episode.airsInCurrentYear,
                            ),
                            null => TitleStrings.comingSoon,
                          },
                        ),
                      )
                    else if (_isFinished)
                      Positioned(
                        top: AppSpacing.s,
                        left: AppSpacing.s,
                        child: TitleEpisodeBadge.watched(
                          key: Key('episode_watched_$id'),
                          label: TitleStrings.watched,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: textBlockHeightOf(context),
              child: Opacity(
                opacity: _contentOpacity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      _title,
                      style: textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _meta,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: _onTap != null,
      label: _title,
      excludeSemantics: true,
      child: card,
    );
  }
}
