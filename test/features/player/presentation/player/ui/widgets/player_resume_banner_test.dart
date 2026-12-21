import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_resume_banner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockPlayerCubit extends MockCubit<PlayerState> implements PlayerCubit;

void main() {
  late _MockPlayerCubit cubit;

  setUp(() => cubit = _MockPlayerCubit());

  Future<void> pumpBanner(WidgetTester tester, PlayerState state) {
    whenListen(cubit, const Stream<PlayerState>.empty(), initialState: state);
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<PlayerCubit>.value(
            value: cubit,
            child: const PlayerResumeBanner(),
          ),
        ),
      ),
    );
  }

  testWidgets('TC13: an offer shows the prompt with resume and dismiss, '
      'no offer shows nothing', (tester) async {
    await pumpBanner(
      tester,
      const PlayerState(resumeOffer: Duration(minutes: 45)),
    );

    expect(find.text('Продолжить просмотр с 45:00?'), findsOneWidget);

    await tester.tap(find.text(PlayerStrings.resume));
    verify(cubit.acceptResume).called(1);

    await tester.tap(find.byTooltip(PlayerStrings.dismissResume));
    verify(cubit.dismissResume).called(1);

    cubit = _MockPlayerCubit();
    await pumpBanner(tester, const PlayerState());

    expect(find.byKey(const Key('player_resume_banner')), findsNothing);
  });
}
