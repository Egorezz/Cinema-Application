import 'dart:async';

import 'package:cinema_app/features/player/presentation/player/ui/widgets/seek_direction.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

class PlayerVideoGestures extends StatefulWidget {
  const PlayerVideoGestures({
    required this._onTouchTap,
    required this._onPointerTap,
    required this._onDoubleTap,
    super.key,
    this._onPointerDoubleTap,
  });

  final VoidCallback _onTouchTap;
  final VoidCallback _onPointerTap;
  final VoidCallback? _onPointerDoubleTap;
  final ValueChanged<SeekDirection> _onDoubleTap;

  @override
  State<PlayerVideoGestures> createState() => _PlayerVideoGesturesState();
}

class _PlayerVideoGesturesState extends State<PlayerVideoGestures> {
  Timer? _pendingTap;
  Offset? _pendingTapPosition;

  void _onPointerTapUp(Offset position) {
    final onPointerDoubleTap = widget._onPointerDoubleTap;
    if (onPointerDoubleTap == null) {
      widget._onPointerTap();
      return;
    }
    final pendingPosition = _pendingTapPosition;
    final isDoubleTap =
        (_pendingTap?.isActive ?? false) &&
        pendingPosition != null &&
        (position - pendingPosition).distance <= kDoubleTapSlop;
    if (isDoubleTap) {
      _pendingTap?.cancel();
      _pendingTapPosition = null;
      onPointerDoubleTap();
      return;
    }
    _pendingTap?.cancel();
    _pendingTapPosition = position;
    _pendingTap = Timer(kDoubleTapTimeout, widget._onPointerTap);
  }

  @override
  void dispose() {
    _pendingTap?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('player_video_area'),
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) => details.kind == PointerDeviceKind.touch
          ? widget._onTouchTap()
          : _onPointerTapUp(details.globalPosition),
      child: LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          supportedDevices: const {PointerDeviceKind.touch},
          onDoubleTapDown: (details) => widget._onDoubleTap(
            details.localPosition.dx < constraints.maxWidth / 2
                ? SeekDirection.backward
                : SeekDirection.forward,
          ),
        ),
      ),
    );
  }
}
