import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class PlayerSeekBar extends StatefulWidget {
  const PlayerSeekBar({
    required this._position,
    required this._duration,
    required this._bufferedEnd,
    required this._onSeek,
    super.key,
  });

  final Duration _position;
  final Duration _duration;
  final Duration _bufferedEnd;
  final ValueChanged<Duration> _onSeek;

  @override
  State<PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<PlayerSeekBar> {
  double? _dragSeconds;

  double get _maxSeconds => _seconds(widget._duration);

  bool get _enabled => _maxSeconds > 0;

  double _seconds(Duration value) => value.inMilliseconds / 1000;

  double _clamp(double value) =>
      _enabled ? value.clamp(0, _maxSeconds).toDouble() : 0;

  void _onChanged(double value) => setState(() => _dragSeconds = value);

  void _onChangeEnd(double value) {
    setState(() => _dragSeconds = null);
    widget._onSeek(Duration(milliseconds: (_clamp(value) * 1000).round()));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: PlayerStrings.seek,
      child: Slider(
        key: const Key('player_seek_slider'),
        max: _enabled ? _maxSeconds : 1,
        value: _clamp(_dragSeconds ?? _seconds(widget._position)),
        secondaryTrackValue: _clamp(_seconds(widget._bufferedEnd)),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.m,
          AppSpacing.m,
          AppSpacing.m,
          AppSpacing.xs,
        ),
        onChanged: _enabled ? _onChanged : null,
        onChangeEnd: _enabled ? _onChangeEnd : null,
      ),
    );
  }
}
