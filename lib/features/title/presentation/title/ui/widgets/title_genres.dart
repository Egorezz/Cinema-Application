import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_genre_chip.dart';
import 'package:material_ui/material_ui.dart';

class TitleGenres extends StatelessWidget {
  const TitleGenres({required this._genres, super.key, this._centered = false});

  final List<String> _genres;
  final bool _centered;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.s,
      runSpacing: AppSpacing.s,
      alignment: _centered ? WrapAlignment.center : WrapAlignment.start,
      children: [for (final genre in _genres) TitleGenreChip(label: genre)],
    );
  }
}
