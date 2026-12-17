import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/get_title_details.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fake_title_details_repository.dart';

void main() {
  const details = TitleDetails(id: 3, type: TitleType.movie, title: 'Фильм');

  late FakeTitleDetailsRepository repository;

  setUp(() => repository = FakeTitleDetailsRepository(result: details));

  TitleCubit build() => TitleCubit(
    titleId: 3,
    getTitleDetails: GetTitleDetails(repository: repository),
  );

  blocTest<TitleCubit, TitleState>(
    'TC10: load emits success with the details of its title',
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [
      TitleState(status: TitleStatus.success, details: details),
    ],
    verify: (_) => expect(repository.calls, [3]),
  );

  blocTest<TitleCubit, TitleState>(
    'TC11: a missing title emits notFound',
    setUp: () => repository.result = null,
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [TitleState(status: TitleStatus.notFound)],
  );

  blocTest<TitleCubit, TitleState>(
    'TC12: a network failure emits failure',
    setUp: () => repository.failure = const TitleNetworkFailure(),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [
      TitleState(status: TitleStatus.failure, failure: TitleNetworkFailure()),
    ],
  );

  blocTest<TitleCubit, TitleState>(
    'TC13: retry after a failure emits loading then success',
    build: build,
    seed: () => const TitleState(
      status: TitleStatus.failure,
      failure: TitleNetworkFailure(),
    ),
    act: (cubit) => cubit.retry(),
    expect: () => const [
      TitleState(),
      TitleState(status: TitleStatus.success, details: details),
    ],
  );
}
