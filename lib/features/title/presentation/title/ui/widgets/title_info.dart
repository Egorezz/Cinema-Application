import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_genres.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_meta.dart';
import 'package:material_ui/material_ui.dart';

class TitleInfo extends StatelessWidget {
  const TitleInfo({
    required this._details,
    super.key,
    this._onDark = false,
    this._centered = false,
  });

  final TitleDetails _details;
  final bool _onDark;
  final bool _centered;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final textAlign = _centered ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: _centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          _details.title,
          key: const Key('title_name'),
          textAlign: textAlign,
          style: textTheme.headlineMedium?.copyWith(
            color: _onDark ? AppColors.onHeader : null,
          ),
        ),
        if (_details.originalTitle case final original?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            original,
            textAlign: textAlign,
            style: textTheme.bodyMedium?.copyWith(
              color: _onDark
                  ? AppColors.onHeader.withValues(alpha: 0.7)
                  : AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.m),
        TitleMeta(
          type: _details.type,
          year: _details.year,
          rating: _details.rating,
          onDark: _onDark,
          centered: _centered,
        ),
        if (_details.genres.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.m),
          TitleGenres(
            key: const Key('title_genres'),
            genres: _details.genres,
            centered: _centered,
          ),
        ],
      ],
    );
  }
}
