import 'package:cinema_app/core/l10n/ui_kit_strings.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class PostersDemo extends StatelessWidget {
  const PostersDemo({super.key});

  static const _missingPosterPath = '/cinema-app-missing.jpg';
  static const _count = 6;

  @override
  Widget build(BuildContext context) {
    const titles = UiKitStrings.sampleTitles;
    return ResponsiveGrid(
      itemCount: _count,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) => PosterCard(
        title: index == 0 ? UiKitStrings.longTitle : titles[index - 1],
        subtitle: UiKitStrings.sampleYears[index],
        posterPath: index == 1 ? _missingPosterPath : null,
        onTap: () {},
      ),
    );
  }
}
