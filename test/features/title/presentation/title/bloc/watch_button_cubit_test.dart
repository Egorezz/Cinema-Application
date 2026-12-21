import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/get_watch_target.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fake_watch_target_repository.dart';

void main() {
  const target = MovieWatchTarget(titleId: 7, isContinuation: true);

  late FakeWatchTargetRepository repository;

  setUp(() => repository = FakeWatchTargetRepository(result: target));

  WatchButtonCubit build() => WatchButtonCubit(
    titleId: 7,
    type: TitleType.movie,
    getWatchTarget: GetWatchTarget(repository: repository),
  );

  blocTest<WatchButtonCubit, WatchButtonState>(
    'TC6: load emits the target of its title and type',
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [
      WatchButtonState(status: WatchButtonStatus.success, target: target),
    ],
    verify: (_) => expect(repository.calls, [(7, TitleType.movie)]),
  );

  blocTest<WatchButtonCubit, WatchButtonState>(
    'TC6: nothing to watch emits success without a target',
    setUp: () => repository.result = null,
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [WatchButtonState(status: WatchButtonStatus.success)],
  );

  blocTest<WatchButtonCubit, WatchButtonState>(
    'TC6: a failed load emits failure',
    setUp: () => repository.failure = const TitleNetworkFailure(),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [WatchButtonState(status: WatchButtonStatus.failure)],
  );
}
