import 'package:material_ui/material_ui.dart';

class PlayerControlsFade extends StatelessWidget {
  const PlayerControlsFade({
    required this._visible,
    required this._child,
    super.key,
  });

  final bool _visible;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: IgnorePointer(
        ignoring: !_visible,
        child: ExcludeSemantics(excluding: !_visible, child: _child),
      ),
    );
  }
}
