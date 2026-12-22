import 'dart:ui';

import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_season_chip.dart';
import 'package:material_ui/material_ui.dart';

class PlayerSeasonSelector extends StatelessWidget {
  const PlayerSeasonSelector({
    required this._seasonNumbers,
    required this._selectedSeason,
    required this._onSelected,
    super.key,
  });

  final List<int> _seasonNumbers;
  final int? _selectedSeason;
  final ValueChanged<int> _onSelected;

  @override
  Widget build(BuildContext context) {
    if (_seasonNumbers.length < 2) return const SizedBox.shrink();
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context)
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.m,
          0,
          AppSpacing.m,
          AppSpacing.s,
        ),
        child: Row(
          spacing: AppSpacing.s,
          children: [
            for (final number in _seasonNumbers)
              PlayerSeasonChip(
                key: Key('episode_picker_season_$number'),
                label: TitleStrings.season(number),
                isSelected: number == _selectedSeason,
                onTap: () => _onSelected(number),
              ),
          ],
        ),
      ),
    );
  }
}
