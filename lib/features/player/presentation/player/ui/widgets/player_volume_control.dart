import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/presentation/player/ui/phone_screen.dart';
import 'package:material_ui/material_ui.dart';

class PlayerVolumeControl extends StatelessWidget {
  const PlayerVolumeControl({
    required this._volume,
    required this._isMuted,
    required this._onToggleMute,
    required this._onVolumeChanged,
    super.key,
  });

  static const double _sliderWidth = 120;

  final double _volume;
  final bool _isMuted;
  final VoidCallback _onToggleMute;
  final ValueChanged<double> _onVolumeChanged;

  bool get _isSilent => _isMuted || _volume == 0;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('player_mute_button'),
          tooltip: _isMuted ? PlayerStrings.unmute : PlayerStrings.mute,
          onPressed: _onToggleMute,
          visualDensity: VisualDensity.compact,
          icon: Icon(_isSilent ? Icons.volume_off : Icons.volume_up),
        ),
        if (!context.isPhoneScreen)
          SizedBox(
            width: _sliderWidth,
            child: Semantics(
              label: PlayerStrings.volume,
              child: Slider(
                key: const Key('player_volume_slider'),
                value: _isMuted ? 0 : _volume.clamp(0, 1).toDouble(),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
                onChanged: _onVolumeChanged,
              ),
            ),
          ),
      ],
    );
  }
}
