import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/duration_format.dart';
import 'package:cinema_app/features/player/presentation/player/ui/phone_screen.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_surface.dart';
import 'package:material_ui/material_ui.dart';

class PlayerSeekPreview extends StatelessWidget {
  const PlayerSeekPreview({
    required this._position,
    required this._frame,
    required this._viewType,
    required this._viewParams,
    super.key,
  });

  static const _phoneFrameSize = Size(160, 90);
  static const _frameSize = Size(240, 135);
  static const double _borderWidth = 2;
  static const double _spinnerSize = 24;
  static const double _spinnerStroke = 2;
  static const _radius = BorderRadius.all(Radius.circular(AppSpacing.radiusS));

  final Duration _position;
  final SeekPreviewFrame _frame;
  final String _viewType;
  final Object _viewParams;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('player_seek_preview'),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_frame != SeekPreviewFrame.unavailable) ...[
          DecoratedBox(
            key: const Key('player_seek_preview_frame'),
            position: DecorationPosition.foreground,
            decoration: const BoxDecoration(
              border: Border.fromBorderSide(
                BorderSide(color: AppColors.accent, width: _borderWidth),
              ),
              borderRadius: _radius,
            ),
            child: ClipRRect(
              borderRadius: _radius,
              child: SizedBox.fromSize(
                size: context.isPhoneScreen ? _phoneFrameSize : _frameSize,
                child: ColoredBox(
                  color: AppColors.playerBackground,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PlayerSurface(
                        viewType: _viewType,
                        viewParams: _viewParams,
                      ),
                      if (_frame == SeekPreviewFrame.loading)
                        const ColoredBox(
                          key: Key('player_seek_preview_placeholder'),
                          color: AppColors.playerBackground,
                          child: Center(
                            child: SizedBox.square(
                              dimension: _spinnerSize,
                              child: CircularProgressIndicator(
                                color: AppColors.onPlayer,
                                strokeWidth: _spinnerStroke,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.playerScrim,
            borderRadius: _radius,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              _position.playerTime,
              key: const Key('player_seek_preview_time'),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.onPlayer),
            ),
          ),
        ),
      ],
    );
  }
}
