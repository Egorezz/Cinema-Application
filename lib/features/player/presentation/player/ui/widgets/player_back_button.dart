import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PlayerBackButton extends StatelessWidget {
  const PlayerBackButton({super.key, this._color});

  final Color? _color;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('player_back_button'),
      tooltip: PlayerStrings.back,
      color: _color,
      onPressed: () => _back(context),
      icon: const Icon(Icons.arrow_back),
    );
  }
}
