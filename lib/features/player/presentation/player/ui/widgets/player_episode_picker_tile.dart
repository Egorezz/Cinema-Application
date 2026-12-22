import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/tmdb_image_url.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:material_ui/material_ui.dart';

class PlayerEpisodePickerTile extends StatelessWidget {
  const PlayerEpisodePickerTile({
    required this._episode,
    required this._isCurrent,
    required this._onTap,
    super.key,
  });

  static const double _imageWidth = 112;
  static const double _imageAspectRatio = 16 / 9;
  static const double _currentBorderWidth = 3;
  static const double _currentBackgroundOpacity = 0.12;
  static const double _dimmedOpacity = 0.5;

  final Episode _episode;
  final bool _isCurrent;
  final VoidCallback? _onTap;

  bool get _isFinished => _episode.progress?.isFinished ?? false;

  bool get _isDimmed => !_isCurrent && (_isFinished || !_episode.isAired);

  String get _title => switch (_episode.name) {
    final name? => TitleStrings.episodeName(_episode.episodeNumber, name),
    null => TitleStrings.episodeFallbackName(_episode.episodeNumber),
  };

  String get _details {
    if (!_episode.isAired) {
      return switch (_episode.airDate) {
        final date? => TitleStrings.releasesOn(
          date,
          withYear: !_episode.airsInCurrentYear,
        ),
        null => TitleStrings.comingSoon,
      };
    }
    return TitleStrings.episodeMeta([
      if (_episode.runtimeMinutes case final minutes?)
        TitleStrings.runtime(minutes),
      if (_isFinished) TitleStrings.watched,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final progress = _episode.progress;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: _onTap != null,
        selected: _isCurrent,
        child: Material(
          color: _isCurrent
              ? AppColors.onPlayer.withValues(alpha: _currentBackgroundOpacity)
              : Colors.transparent,
          child: InkWell(
            onTap: _onTap,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: _isCurrent ? AppColors.accent : Colors.transparent,
                    width: _currentBorderWidth,
                  ),
                ),
              ),
              child: Opacity(
                opacity: _isDimmed ? _dimmedOpacity : 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.m,
                    vertical: AppSpacing.s,
                  ),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: SizedBox(
                          width: _imageWidth,
                          child: AspectRatio(
                            aspectRatio: _imageAspectRatio,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusS,
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  TmdbImage(
                                    path: _episode.imagePath,
                                    kind: TmdbImageKind.still,
                                  ),
                                  if (progress != null &&
                                      !progress.isFinished &&
                                      progress.positionSec > 0)
                                    Align(
                                      alignment: Alignment.bottomCenter,
                                      child: LinearProgressIndicator(
                                        key: Key(
                                          'episode_picker_progress_'
                                          '${_episode.id}',
                                        ),
                                        value: progress.fraction,
                                        color: AppColors.accent,
                                        backgroundColor: AppColors.playerScrim,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _title,
                              style: textTheme.titleSmall?.copyWith(
                                color: AppColors.onPlayer,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (_details.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                _details,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.border,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
