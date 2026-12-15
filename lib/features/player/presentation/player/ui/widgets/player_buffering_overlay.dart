import 'package:material_ui/material_ui.dart';

class PlayerBufferingOverlay extends StatelessWidget {
  const PlayerBufferingOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: Center(
        child: CircularProgressIndicator(key: Key('player_buffering')),
      ),
    );
  }
}
