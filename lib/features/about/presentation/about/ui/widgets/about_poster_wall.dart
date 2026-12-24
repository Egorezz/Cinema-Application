import 'dart:math' as math;

import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class AboutPosterWall extends StatelessWidget {
  const AboutPosterWall({super.key});

  static const posters = [
    'assets/images/posters/the_cheat.jpg',
    'assets/images/posters/with_wings_outspread.jpg',
    'assets/images/posters/mighty_lak_a_rose.jpg',
    'assets/images/posters/wings.jpg',
    'assets/images/posters/alraune.jpg',
    'assets/images/posters/the_kid.jpg',
    'assets/images/posters/the_finishing_touch.jpg',
    'assets/images/posters/the_trespasser.jpg',
    'assets/images/posters/son_of_the_golden_west.jpg',
    'assets/images/posters/wine_of_youth.jpg',
    'assets/images/posters/brawn_of_the_north.jpg',
    'assets/images/posters/mans_law_and_gods.jpg',
    'assets/images/posters/the_thirteenth_chair.jpg',
    'assets/images/posters/alibi.jpg',
    'assets/images/posters/a_sailor_made_man.jpg',
    'assets/images/posters/the_bond_boy.jpg',
  ];

  static const double _angle = -7 * math.pi / 180;
  static const double _sideOverflowFraction = 0.08;
  static const double _minTopOverflow = 120;
  static const double _tiltMargin = 16;
  static const double _minTileWidth = 150;
  static const double _tileGap = 14;
  static const double _tileAspectRatio = 2 / 3;
  static const int _columnStep = 7;
  static const int _rowStep = 5;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sideOverflow = constraints.maxWidth * _sideOverflowFraction;
          final wallWidth = constraints.maxWidth + sideOverflow * 2;
          final columns = math.max(
            1,
            (wallWidth + _tileGap) ~/ (_minTileWidth + _tileGap),
          );
          final tileWidth = (wallWidth - _tileGap * (columns - 1)) / columns;
          final tileHeight = tileWidth / _tileAspectRatio;
          final tiltRise = constraints.maxWidth / 2 * math.tan(_angle.abs());
          final topOverflow = math.max(_minTopOverflow, tiltRise + _tiltMargin);
          final wallHeight = constraints.maxHeight + topOverflow + tiltRise;
          final rows = ((wallHeight + _tileGap) / (tileHeight + _tileGap))
              .ceil();

          return Stack(
            children: [
              Positioned(
                top: -topOverflow,
                left: -sideOverflow,
                right: -sideOverflow,
                child: Transform.rotate(
                  angle: _angle,
                  child: Column(
                    spacing: _tileGap,
                    children: [
                      for (var row = 0; row < rows; row++)
                        Row(
                          spacing: _tileGap,
                          children: [
                            for (var column = 0; column < columns; column++)
                              Expanded(
                                child: AspectRatio(
                                  aspectRatio: _tileAspectRatio,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusS,
                                    ),
                                    child: Image.asset(
                                      posters[(column * _columnStep +
                                              row * _rowStep) %
                                          posters.length],
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
