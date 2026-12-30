import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/seek_preview_layout_delegate.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_seek_preview.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerSeekPreviewAnchor extends StatefulWidget {
  const PlayerSeekPreviewAnchor({
    required this._duration,
    required this._trackInset,
    required this._child,
    super.key,
  });

  final Duration _duration;
  final double _trackInset;
  final Widget _child;

  @override
  State<PlayerSeekPreviewAnchor> createState() =>
      _PlayerSeekPreviewAnchorState();
}

class _PlayerSeekPreviewAnchorState extends State<PlayerSeekPreviewAnchor> {
  final _portal = OverlayPortalController();

  @override
  void initState() {
    super.initState();
    _portal.show();
  }

  Offset _anchorOf(Duration position, OverlayChildLayoutInfo info) {
    final fraction = (position.inMilliseconds / widget._duration.inMilliseconds)
        .clamp(0, 1);
    final trackWidth = info.childSize.width - 2 * widget._trackInset;
    return MatrixUtils.transformPoint(
      info.childPaintTransform,
      Offset(widget._trackInset + fraction * trackWidth, 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _portal,
      overlayChildBuilder: (context, info) =>
          BlocBuilder<SeekPreviewCubit, SeekPreviewState>(
            builder: (context, state) {
              final position = state.position;
              if (position == null || widget._duration <= Duration.zero) {
                return const SizedBox.shrink();
              }
              final cubit = context.read<SeekPreviewCubit>();
              return IgnorePointer(
                child: ExcludeSemantics(
                  child: CustomSingleChildLayout(
                    delegate: SeekPreviewLayoutDelegate(
                      anchor: _anchorOf(position, info),
                      safePadding: MediaQuery.paddingOf(context),
                    ),
                    child: PlayerSeekPreview(
                      position: position,
                      frame: state.frame,
                      viewType: cubit.viewType,
                      viewParams: cubit.viewParams,
                    ),
                  ),
                ),
              );
            },
          ),
      child: widget._child,
    );
  }
}
