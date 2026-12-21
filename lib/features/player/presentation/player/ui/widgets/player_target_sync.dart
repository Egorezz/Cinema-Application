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
    this._startAt,
  });

  final PlayerTarget _target;
  final Widget _child;
  final Duration? _startAt;

  @override
  State<PlayerTargetSync> createState() => _PlayerTargetSyncState();
}

class _PlayerTargetSyncState extends State<PlayerTargetSync> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _onHide);
  }

  void _onHide() {
    if (!mounted) return;
    unawaited(context.read<PlayerCubit>().saveProgress());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(PlayerTargetSync oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget._target == oldWidget._target) return;
    unawaited(
      context.read<PlayerCubit>().open(
        widget._target,
        startAt: widget._startAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget._child;
}
