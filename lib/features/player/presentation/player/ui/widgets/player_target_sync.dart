import 'dart:async';

import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerTargetSync extends StatefulWidget {
  const PlayerTargetSync({
    required this._target,
    required this._child,
    super.key,
  });

  final PlayerTarget _target;
  final Widget _child;

  @override
  State<PlayerTargetSync> createState() => _PlayerTargetSyncState();
}

class _PlayerTargetSyncState extends State<PlayerTargetSync> {
  @override
  void didUpdateWidget(PlayerTargetSync oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget._target == oldWidget._target) return;
    unawaited(context.read<PlayerCubit>().open(widget._target));
  }

  @override
  Widget build(BuildContext context) => widget._child;
}
