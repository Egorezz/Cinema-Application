import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerSeekPreviewSync extends StatelessWidget {
  const PlayerSeekPreviewSync({required this._child, super.key});

  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<PlayerCubit, PlayerState>(
      listenWhen: (previous, current) =>
          previous.source != current.source ||
          previous.status != current.status,
      listener: (context, state) => context.read<SeekPreviewCubit>().setSource(
        state.status is PlayerReady ? state.source : null,
      ),
      child: _child,
    );
  }
}
