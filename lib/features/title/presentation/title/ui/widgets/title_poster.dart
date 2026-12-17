import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class TitlePoster extends StatelessWidget {
  const TitlePoster({required this._path, super.key});

  static const double aspectRatio = 2 / 3;

  final String? _path;

  static double widthOf(ScreenSize size) => switch (size) {
    ScreenSize.mobile => 160,
    ScreenSize.tablet => 220,
    ScreenSize.desktop => 280,
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widthOf(context.screenSize),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusM),
          boxShadow: [
            BoxShadow(
              color: AppColors.header.withValues(alpha: 0.5),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusM),
            child: TmdbImage(path: _path),
          ),
        ),
      ),
    );
  }
}
