import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/title/domain/usecases/share_link.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fake_link_share_service.dart';

void main() {
  late FakeLinkShareService service;

  setUp(() => service = FakeLinkShareService());

  TitleShareCubit build() =>
      TitleShareCubit(shareLink: ShareLink(service: service));

  blocTest<TitleShareCubit, TitleShareState>(
    '5.6-TC7: each share emits sharing then the outcome and passes title and '
    'path',
    build: build,
    act: (cubit) async {
      await cubit.share(title: 'Синтел', path: '/title/42');
      await cubit.share(title: 'Синтел', path: '/title/42');
    },
    expect: () => const [
      TitleShareState(status: TitleShareStatus.sharing),
      TitleShareState(status: TitleShareStatus.copied),
      TitleShareState(status: TitleShareStatus.sharing),
      TitleShareState(status: TitleShareStatus.copied),
    ],
    verify: (_) => expect(service.calls, [
      (title: 'Синтел', path: '/title/42'),
      (title: 'Синтел', path: '/title/42'),
    ]),
  );

  blocTest<TitleShareCubit, TitleShareState>(
    '5.6-TC16: regression — a throwing share service ends in failed, so the '
    'button is enabled again',
    build: build,
    setUp: () => service.error = StateError('share glue threw'),
    act: (cubit) => cubit.share(title: 'Синтел', path: '/title/42'),
    expect: () => const [
      TitleShareState(status: TitleShareStatus.sharing),
      TitleShareState(status: TitleShareStatus.failed),
    ],
  );

  test('5.6-TC8: a second share while one is pending does not call the '
      'service again', () async {
    final gate = Completer<void>();
    service.gate = gate.future;
    final cubit = build();
    addTearDown(cubit.close);

    final first = cubit.share(title: 'Синтел', path: '/title/42');
    await cubit.share(title: 'Синтел', path: '/title/42');
    gate.complete();
    await first;

    expect(service.calls, hasLength(1));
    expect(cubit.state, const TitleShareState(status: TitleShareStatus.copied));
  });
}
