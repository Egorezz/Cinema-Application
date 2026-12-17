import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:material_ui/material_ui.dart';

class TitleMeta extends StatelessWidget {
  const TitleMeta({
    required this._type,
    super.key,
    this._year,
    this._rating,
    this._onDark = false,
    this._centered = false,
  });

  final TitleType _type;
  final int? _year;
  final double? _rating;
  final bool _onDark;
  final bool _centered;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge
        ?.copyWith(color: _onDark ? AppColors.onHeader : null);
    return Wrap(
      spacing: AppSpacing.m,
      runSpacing: AppSpacing.xs,
      alignment: _centered ? WrapAlignment.center : WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (_year case final year?)
          Text('$year', key: const Key('title_year'), style: style),
        if (_rating case final rating?)
          Row(
            key: const Key('title_rating'),
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star, size: 20, color: AppColors.accent),
              const SizedBox(width: AppSpacing.xs),
              Text(TitleStrings.rating(rating), style: style),
            ],
          ),
        Text(switch (_type) {
          TitleType.movie => TitleStrings.movie,
          TitleType.series => TitleStrings.series,
        }, style: style),
      ],
    );
  }
}
