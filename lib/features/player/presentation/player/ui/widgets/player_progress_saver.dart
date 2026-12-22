import 'dart:async';

import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerProgressSaver extends StatefulWidget {
  const PlayerProgressSaver({required this._child, super.key});

  final Widget _child;

  @override
  State<PlayerProgressSaver> createState() => _PlayerProgressSaverState();
}

class _PlayerProgressSaverState extends State<PlayerProgressSaver> {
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
  Widget build(BuildContext context) => widget._child;
}
