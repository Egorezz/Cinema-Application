import 'package:cinema_app/features/player/presentation/player/ui/widgets/seek_direction.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

class PlayerVideoGestures extends StatelessWidget {
  const PlayerVideoGestures({
    required this._onTouchTap,
    required this._onPointerTap,
    required this._onDoubleTap,
    super.key,
  });

  final VoidCallback _onTouchTap;
  final VoidCallback _onPointerTap;
  final ValueChanged<SeekDirection> _onDoubleTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('player_video_area'),
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) => details.kind == PointerDeviceKind.touch
          ? _onTouchTap()
          : _onPointerTap(),
      child: LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          supportedDevices: const {PointerDeviceKind.touch},
          onDoubleTapDown: (details) => _onDoubleTap(
            details.localPosition.dx < constraints.maxWidth / 2
                ? SeekDirection.backward
                : SeekDirection.forward,
          ),
        ),
      ),
    );
  }
}
