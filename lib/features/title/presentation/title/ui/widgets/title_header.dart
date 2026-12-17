import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_hero.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_overview.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_sheet.dart';
import 'package:flutter/widgets.dart';

class TitleHeader extends StatelessWidget {
  const TitleHeader({required this._details, super.key});

  final TitleDetails _details;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitleHero(details: _details),
        TitleSheet(
          key: const Key('title_sheet'),
          child: switch (_details.overview) {
            final overview? => TitleOverview(
              key: const Key('title_overview'),
              overview: overview,
            ),
            null => null,
          },
        ),
      ],
    );
  }
}
