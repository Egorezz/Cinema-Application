import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class PlayerSurface extends StatelessWidget {
  const PlayerSurface({required this._viewType, super.key});

  final String _viewType;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return HtmlElementView(viewType: _viewType);
    return const ColoredBox(color: AppColors.playerBackground);
  }
}
