import 'dart:async';
import 'dart:math' as math;

import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_season_chip.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_season_menu_panel.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class TitleSeasonMenu extends StatefulWidget {
  const TitleSeasonMenu({
    required this._seasonNumbers,
    required this._selected,
    required this._onSelected,
    super.key,
  });

  final List<int> _seasonNumbers;
  final int _selected;
  final ValueChanged<int> _onSelected;

  @override
  State<TitleSeasonMenu> createState() => _TitleSeasonMenuState();
}

class _TitleSeasonMenuState extends State<TitleSeasonMenu>
    with SingleTickerProviderStateMixin {
  static const double _gap = AppSpacing.xs / 2;
  static const double _screenMargin = AppSpacing.s;
  static const double _minMenuWidth = 112;
  static const _duration = Duration(milliseconds: 260);

  final _link = LayerLink();
  final _portal = OverlayPortalController();
  final _tapGroup = Object();
  late final _animation = AnimationController(vsync: this, duration: _duration);
  late final _curve = CurvedAnimation(
    parent: _animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late final _fade = CurvedAnimation(
    parent: _animation,
    curve: const Interval(0, 0.3),
  );

  final _chipFocus = FocusNode();

  bool _opensUp = true;
  double _maxHeight = 0;
  double _chipWidth = 0;
  Size? _screenSize;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    if (_screenSize != null && size != _screenSize) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _hideNow());
    }
    _screenSize = size;
  }

  void _hideNow() {
    if (!mounted || !_portal.isShowing) return;
    _animation.value = 0;
    _portal.hide();
  }

  @override
  void dispose() {
    _chipFocus.dispose();
    _fade.dispose();
    _curve.dispose();
    _animation.dispose();
    super.dispose();
  }

  void _toggle() => _portal.isShowing ? _close() : _open();

  void _open() {
    final chip = context.findRenderObject();
    final overlay = Overlay.of(context).context.findRenderObject();
    if (chip is! RenderBox || overlay is! RenderBox) return;
    final top = chip.localToGlobal(Offset.zero, ancestor: overlay).dy;
    final spaceAbove = top - _gap - _screenMargin;
    final spaceBelow =
        overlay.size.height - top - chip.size.height - _gap - _screenMargin;
    final wanted = TitleSeasonMenuPanel.heightFor(widget._seasonNumbers.length);
    setState(() {
      _opensUp = spaceAbove >= wanted || spaceAbove >= spaceBelow;
      _maxHeight = math.max(0, _opensUp ? spaceAbove : spaceBelow);
      _chipWidth = chip.size.width;
    });
    _portal.show();
    _animation.forward();
  }

  Future<void> _close({bool refocusChip = false}) async {
    await _animation.reverse();
    if (!mounted) return;
    _portal.hide();
    if (refocusChip) _chipFocus.requestFocus();
  }

  void _select(int season) {
    unawaited(_close(refocusChip: true));
    widget._onSelected(season);
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => Align(
        alignment: Alignment.topLeft,
        child: CompositedTransformFollower(
          link: _link,
          targetAnchor: _opensUp ? Alignment.topLeft : Alignment.bottomLeft,
          followerAnchor: _opensUp ? Alignment.bottomLeft : Alignment.topLeft,
          offset: Offset(0, _opensUp ? -_gap : _gap),
          child: TapRegion(
            groupId: _tapGroup,
            onTapOutside: (_) => _close(),
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    unawaited(_close(refocusChip: true)),
              },
              child: Focus(
                autofocus: true,
                child: FadeTransition(
                  opacity: _fade,
                  child: SizeTransition(
                    sizeFactor: _curve,
                    alignment: _opensUp
                        ? Alignment.topLeft
                        : Alignment.bottomLeft,
                    child: TitleSeasonMenuPanel(
                      seasonNumbers: widget._seasonNumbers,
                      selected: widget._selected,
                      onSelected: _select,
                      minWidth: math.max(_chipWidth, _minMenuWidth),
                      maxHeight: _maxHeight,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      child: CompositedTransformTarget(
        link: _link,
        child: TapRegion(
          groupId: _tapGroup,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              focusNode: _chipFocus,
              borderRadius: TitleSeasonChip.radius,
              onTap: _toggle,
              child: TitleSeasonChip(
                label: TitleStrings.season(widget._selected),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
