import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_target_sync.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockPlayerCubit extends MockCubit<PlayerState> implements PlayerCubit;

void main() {
  late _MockPlayerCubit cubit;

  setUpAll(() => registerFallbackValue(const EpisodeTarget(0)));

  setUp(() {
    cubit = _MockPlayerCubit();
    whenListen(
      cubit,
      const Stream<PlayerState>.empty(),
      initialState: const PlayerState(),
    );
    when(() => cubit.open(any())).thenAnswer((_) async {});
  });

  Future<void> pumpSync(WidgetTester tester, PlayerTarget target) =>
      tester.pumpWidget(
        BlocProvider<PlayerCubit>.value(
          value: cubit,
          child: PlayerTargetSync(target: target, child: const SizedBox()),
        ),
      );

  testWidgets('TC174: a new route target opens it once, the same target '
      'does nothing', (tester) async {
    await pumpSync(tester, const EpisodeTarget(5));

    verifyNever(() => cubit.open(any()));

    await pumpSync(tester, const EpisodeTarget(6));

    verify(() => cubit.open(const EpisodeTarget(6))).called(1);

    await pumpSync(tester, const EpisodeTarget(6));

    verifyNever(() => cubit.open(any()));
  });

  testWidgets('TC14: hiding the page saves the progress once', (tester) async {
    when(() => cubit.saveProgress()).thenAnswer((_) async {});
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await pumpSync(tester, const EpisodeTarget(5));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();

    verify(() => cubit.saveProgress()).called(1);
  });
}
