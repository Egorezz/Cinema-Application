import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_seek_preview_sync.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockPlayerCubit extends MockCubit<PlayerState> implements PlayerCubit;

class _MockSeekPreviewCubit extends MockCubit<SeekPreviewState>
    implements SeekPreviewCubit;

void main() {
  testWidgets('TC238: the preview gets the source only while the player is '
      'ready with one', (tester) async {
    final source = VideoSource(
      id: 1,
      url: Uri.parse('https://cdn.example.com/a.m3u8'),
      format: VideoFormat.hls,
    );
    final ready = PlayerState(status: const PlayerReady(), source: source);
    final updates = StreamController<PlayerState>();
    addTearDown(updates.close);
    final player = _MockPlayerCubit();
    whenListen(player, updates.stream, initialState: const PlayerState());
    final preview = _MockSeekPreviewCubit();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<PlayerCubit>.value(value: player),
          BlocProvider<SeekPreviewCubit>.value(value: preview),
        ],
        child: const PlayerSeekPreviewSync(child: SizedBox()),
      ),
    );

    for (final (state, expected) in [
      (ready, source),
      (
        ready.copyWith(status: const PlayerFailed(PlayerPlaybackFailure())),
        null,
      ),
      (ready, source),
      (ready.copyWith(clearSource: true), null),
    ]) {
      updates.add(state);
      await tester.pump();

      verify(() => preview.setSource(expected)).called(1);
    }
    verifyNever(() => preview.setSource(any()));
  });
}
