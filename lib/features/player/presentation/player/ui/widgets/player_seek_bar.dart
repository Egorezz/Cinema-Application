import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_seek_preview_anchor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerSeekBar extends StatefulWidget {
  const PlayerSeekBar({
    required this._position,
    required this._duration,
    required this._bufferedEnd,
    required this._onSeek,
    required this._onScrubStart,
    required this._onScrubEnd,
    super.key,
  });

  final Duration _position;
  final Duration _duration;
  final Duration _bufferedEnd;
  final ValueChanged<Duration> _onSeek;
  final VoidCallback _onScrubStart;
  final VoidCallback _onScrubEnd;

  @override
  State<PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<PlayerSeekBar> {
  static const double _trackInset = AppSpacing.m;

  double? _dragSeconds;
  bool _isScrubbing = false;
  bool _isMouseOver = false;
  bool _isMousePress = false;
  double _mouseX = 0;

  double get _maxSeconds => _seconds(widget._duration);

  bool get _enabled => _maxSeconds > 0;

  double _seconds(Duration value) => value.inMilliseconds / 1000;

  double _clamp(double value) =>
      _enabled ? value.clamp(0, _maxSeconds).toDouble() : 0;

  Duration _positionOf(double value) =>
      Duration(milliseconds: (_clamp(value) * 1000).round());

  void _showPreview(double value) =>
      context.read<SeekPreviewCubit>().show(_positionOf(value));

  void _hidePreview() => context.read<SeekPreviewCubit>().hide();

  void _onHover(PointerHoverEvent event) {
    if (event.kind == PointerDeviceKind.touch) return;
    _trackMouse(event);
    if (!_enabled || _isScrubbing) return;
    _showPreviewAt(event.localPosition.dx);
  }

  void _showPreviewAt(double x) {
    final trackWidth = (context.size?.width ?? 0) - 2 * _trackInset;
    if (trackWidth <= 0) return;
    final fraction = (x - _trackInset) / trackWidth;
    _showPreview(fraction.clamp(0, 1) * _maxSeconds);
  }

  void _onEnter(PointerEnterEvent event) => _isMouseOver = true;

  void _onExit(PointerExitEvent event) {
    _isMouseOver = false;
    if (!_isScrubbing) _hidePreview();
  }

  void _onPointerDown(PointerDownEvent event) {
    _isMousePress = event.kind == PointerDeviceKind.mouse;
    _trackMouse(event);
  }

  void _trackMouse(PointerEvent event) {
    if (event.kind == PointerDeviceKind.mouse) _mouseX = event.localPosition.dx;
  }

  void _onChangeStart(double value) {
    _isScrubbing = true;
    widget._onScrubStart();
    _showPreview(value);
  }

  void _onChanged(double value) {
    setState(() => _dragSeconds = value);
    _showPreview(value);
  }

  void _onChangeEnd(double value) {
    _isScrubbing = false;
    setState(() => _dragSeconds = null);
    if (_isMousePress && _isMouseOver) {
      _showPreviewAt(_mouseX);
    } else {
      _hidePreview();
    }
    _isMousePress = false;
    widget._onScrubEnd();
    widget._onSeek(_positionOf(value));
  }

  @override
  void didUpdateWidget(PlayerSeekBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_enabled || !_isScrubbing) return;
    _isScrubbing = false;
    _isMousePress = false;
    _dragSeconds = null;
    widget._onScrubEnd();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: PlayerStrings.seek,
      child: PlayerSeekPreviewAnchor(
        duration: widget._duration,
        trackInset: _trackInset,
        child: MouseRegion(
          onEnter: _onEnter,
          onHover: _onHover,
          onExit: _onExit,
          child: Listener(
            onPointerDown: _onPointerDown,
            onPointerMove: _trackMouse,
            child: Slider(
              key: const Key('player_seek_slider'),
              max: _enabled ? _maxSeconds : 1,
              value: _clamp(_dragSeconds ?? _seconds(widget._position)),
              secondaryTrackValue: _clamp(_seconds(widget._bufferedEnd)),
              padding: const EdgeInsets.fromLTRB(
                _trackInset,
                AppSpacing.m,
                _trackInset,
                AppSpacing.xs,
              ),
              onChangeStart: _enabled ? _onChangeStart : null,
              onChanged: _enabled ? _onChanged : null,
              onChangeEnd: _enabled ? _onChangeEnd : null,
            ),
          ),
        ),
      ),
    );
  }
}
