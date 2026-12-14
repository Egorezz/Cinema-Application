import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/tmdb_image.dart';
import 'package:material_ui/material_ui.dart';

class PosterCard extends StatelessWidget {
  const PosterCard({
    required this._title,
    super.key,
    this._posterPath,
    this._subtitle,
    this._onTap,
  });

  static const double baseTextAreaHeight = 76;

  static double textAreaHeightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(baseTextAreaHeight);

  final String _title;
  final String? _posterPath;
  final String? _subtitle;
  final VoidCallback? _onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: _onTap != null,
      label: _title,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: _onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusM),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 2 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusM),
                  child: TmdbImage(path: _posterPath),
                ),
              ),
              SizedBox(
                height: textAreaHeightOf(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      _title,
                      style: textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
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
    );
  }
}
