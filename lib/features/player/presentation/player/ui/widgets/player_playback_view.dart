import 'dart:async';

import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_back_button.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_buffering_overlay.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_center_controls.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_controls_bar.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_controls_fade.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_episode_picker_button.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_resume_banner.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_seek_hint.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_video_gestures.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/seek_direction.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerPlaybackView extends StatefulWidget {
  const PlayerPlaybackView({super.key});

  @override
  State<PlayerPlaybackView> createState() => _PlayerPlaybackViewState();
}

class _PlayerPlaybackViewState extends State<PlayerPlaybackView> {
  static const _hintDuration = Duration(milliseconds: 800);
  static const _hideDelay = Duration(seconds: 3);
  static const _leaveHideDelay = Duration(milliseconds: 150);

  SeekDirection? _hint;
  Timer? _hintTimer;
  Timer? _hideTimer;
  bool _controlsVisible = true;
  bool _pointerOverBar = false;
  bool _isScrubbing = false;

  @override
  void initState() {
    super.initState();
    _scheduleHide();
  }

  void _onPointerExit(PointerExitEvent event) {
    if (event.kind == PointerDeviceKind.touch) return;
    _pointerOverBar = false;
    if (_controlsVisible) _scheduleHide(_leaveHideDelay);
  }

  void _onBarEnter(PointerEnterEvent event) {
    if (event.kind == PointerDeviceKind.touch) return;
    _pointerOverBar = true;
    _hideTimer?.cancel();
  }

  void _onBarExit(PointerExitEvent event) {
    _pointerOverBar = false;
  }

  void _onScrubStart() {
    _isScrubbing = true;
    _hideTimer?.cancel();
  }

  void _onScrubEnd() {
    _isScrubbing = false;
    _scheduleHide();
  }

  void _toggleFullscreen() {
    unawaited(context.read<PlayerCubit>().toggleFullscreen());
  }

  void _scheduleHide([Duration delay = _hideDelay]) {
    _hideTimer?.cancel();
    if (_pointerOverBar || _isScrubbing) return;
    if (!context.read<PlayerCubit>().state.playback.isPlaying) return;
    _hideTimer = Timer(delay, () {
      if (!mounted) return;
      if (context.read<PlayerCubit>().state.playback.isPlaying) _hide();
    });
  }

  void _show() {
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  void _hide() {
    _hideTimer?.cancel();
    setState(() => _controlsVisible = false);
  }

  void _onPointerActivity(PointerEvent event) {
    if (event.kind == PointerDeviceKind.touch) {
      if (_controlsVisible) _scheduleHide();
      return;
    }
    _show();
  }

  void _onTouchTap() {
    if (_isScrubbing) return;
    if (_controlsVisible) {
      _hide();
    } else {
      _show();
    }
  }

  void _onPlayingChanged(BuildContext context, PlayerState state) {
    if (state.playback.isPlaying) {
      _scheduleHide();
      return;
    }
    _hideTimer?.cancel();
    setState(() => _controlsVisible = true);
  }

  void _seek(SeekDirection direction) {
    final cubit = context.read<PlayerCubit>();
    if (cubit.state.playback.duration <= Duration.zero) return;
    switch (direction) {
      case SeekDirection.backward:
        cubit.seekBackward();
      case SeekDirection.forward:
        cubit.seekForward();
    }
    _hintTimer?.cancel();
    _hintTimer = Timer(_hintDuration, () {
      if (mounted) setState(() => _hint = null);
    });
    setState(() => _hint = direction);
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlayerCubit>();
    final hint = _hint;
    return BlocListener<PlayerCubit, PlayerState>(
      listenWhen: (previous, current) =>
          previous.playback.isPlaying != current.playback.isPlaying,
      listener: _onPlayingChanged,
      child: MouseRegion(
        onExit: _onPointerExit,
        cursor: _controlsVisible ? MouseCursor.defer : SystemMouseCursors.none,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onPointerActivity,
          onPointerMove: _onPointerActivity,
          onPointerHover: _onPointerActivity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PlayerVideoGestures(
                onTouchTap: _onTouchTap,
                onPointerTap: cubit.togglePlay,
                onPointerDoubleTap: cubit.canToggleFullscreen
                    ? _toggleFullscreen
                    : null,
                onDoubleTap: _seek,
              ),
              if (hint != null) PlayerSeekHint(direction: hint),
              BlocSelector<
                PlayerCubit,
                PlayerState,
                (PlaybackSnapshot, bool, EpisodeNavigation)
              >(
                selector: (state) =>
                    (state.playback, state.isFullscreen, state.navigation),
                builder: (context, selected) {
                  final (playback, isFullscreen, navigation) = selected;
                  final shown = _controlsVisible || !playback.isPlaying;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      PlayerControlsFade(
                        visible: shown,
                        child: PlayerCenterControls(
                          isPlaying: playback.isPlaying,
                          onTogglePlay: cubit.togglePlay,
                          onSeekBackward: () => _seek(SeekDirection.backward),
                          onSeekForward: () => _seek(SeekDirection.forward),
                        ),
                      ),
                      if (playback.isBuffering)
                        PlayerBufferingOverlay(hasBackdrop: !shown),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: MouseRegion(
                          onEnter: _onBarEnter,
                          onExit: _onBarExit,
                          child: PlayerControlsFade(
                            visible: shown,
                            child: PlayerControlsBar(
                              playback: playback,
                              isFullscreen: isFullscreen,
                              navigation: navigation,
                              onScrubStart: _onScrubStart,
                              onScrubEnd: _onScrubEnd,
                            ),
                          ),
                        ),
                      ),
                      PlayerControlsFade(
                        visible: shown,
                        child: SafeArea(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const PlayerBackButton(
                                  color: AppColors.onPlayer,
                                ),
                                if (cubit.target is EpisodeTarget)
                                  const PlayerEpisodePickerButton(
                                    color: AppColors.onPlayer,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.s,
                      kMinInteractiveDimension + AppSpacing.s,
                      AppSpacing.s,
                      AppSpacing.s,
                    ),
                    child: PlayerResumeBanner(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
