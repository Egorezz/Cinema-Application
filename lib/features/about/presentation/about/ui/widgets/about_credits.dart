import 'dart:math' as math;

import 'package:cinema_app/core/l10n/about_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/features/about/presentation/about/ui/credits_roll_delegate.dart';
import 'package:cinema_app/features/about/presentation/about/ui/widgets/about_credits_list.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

class AboutCredits extends StatefulWidget {
  const AboutCredits({super.key});

  @override
  State<AboutCredits> createState() => _AboutCreditsState();
}

class _AboutCreditsState extends State<AboutCredits>
    with SingleTickerProviderStateMixin {
  static const double _speed = 70;
  static const double _minVisibleFraction = 0.35;
  static const double _minHeight = 600;
  static const double _extraHeight = 40;
  static const double _fadeHeight = 110;
  static const double _staticPadding = 80;
  static const double _focusBorderWidth = 2;

  final ValueNotifier<double> _distance = ValueNotifier(0);
  late final Ticker _ticker;
  late final CreditsRollDelegate _delegate = CreditsRollDelegate(
    distance: _distance,
  );
  ScrollPosition? _position;
  Duration _lastElapsed = Duration.zero;
  bool _isPaused = false;
  bool _isStatic = false;
  bool _isFocusShown = false;
  double _height = _minHeight;

  late final Map<Type, Action<Intent>> _actions = {
    ActivateIntent: CallbackAction<ActivateIntent>(
      onInvoke: (_) => _togglePause(),
    ),
    ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
      onInvoke: (_) => _togglePause(),
    ),
  };

  bool get _isVisibleEnough {
    final position = _position;
    final box = context.findRenderObject();
    if (position == null || box is! RenderBox || !box.hasSize) return false;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return false;

    final top = viewport.getOffsetToReveal(box, 0).offset - position.pixels;
    final bottom = top + box.size.height;
    final visibleHeight =
        math.min(bottom, position.viewportDimension) - math.max(top, 0);
    return visibleHeight >= box.size.height * _minVisibleFraction;
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _height = math.max(
      _minHeight,
      MediaQuery.sizeOf(context).height + _extraHeight,
    );
    _isStatic = MediaQuery.disableAnimationsOf(context);
    final position = Scrollable.of(context).position;
    if (position != _position) {
      _position?.removeListener(_syncTicker);
      _position = position..addListener(_syncTicker);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncTicker());
  }

  @override
  void dispose() {
    _position?.removeListener(_syncTicker);
    _ticker.dispose();
    _distance.dispose();
    super.dispose();
  }

  void _syncTicker() {
    if (!mounted) return;
    final shouldRoll = !_isStatic && !_isPaused && _isVisibleEnough;
    if (shouldRoll == _ticker.isActive) return;
    if (shouldRoll) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final delta = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    _distance.value +=
        _speed * delta.inMicroseconds / Duration.microsecondsPerSecond;
  }

  void _togglePause() {
    setState(() => _isPaused = !_isPaused);
    _syncTicker();
  }

  @override
  Widget build(BuildContext context) {
    if (_isStatic) {
      return const ColoredBox(
        color: AppColors.header,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: _staticPadding),
          child: AboutCreditsList(),
        ),
      );
    }

    final fadeStop = _fadeHeight / _height;
    final transparent = AppColors.header.withValues(alpha: 0);

    return Semantics(
      container: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        actions: _actions,
        onShowFocusHighlight: (isShown) =>
            setState(() => _isFocusShown = isShown),
        child: Semantics(
          button: true,
          label: _isPaused
              ? AboutStrings.resumeCredits
              : AboutStrings.pauseCredits,
          onTap: _togglePause,
          explicitChildNodes: true,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: _isFocusShown
                  ? Border.all(
                      color: AppColors.onHeader,
                      width: _focusBorderWidth,
                    )
                  : null,
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: _togglePause,
              child: RepaintBoundary(
                child: Container(
                  height: _height,
                  color: AppColors.header,
                  foregroundDecoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.header,
                        transparent,
                        transparent,
                        AppColors.header,
                      ],
                      stops: [0, fadeStop, 1 - fadeStop, 1],
                    ),
                  ),
                  child: ClipRect(
                    child: CustomSingleChildLayout(
                      delegate: _delegate,
                      child: const RepaintBoundary(child: AboutCreditsList()),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
