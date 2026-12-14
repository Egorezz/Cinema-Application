import 'package:cinema_app/core/ui/tmdb_image_url.dart';
import 'package:cinema_app/core/ui/widgets/skeleton.dart';
import 'package:cinema_app/core/ui/widgets/tmdb_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('TC4: backdrop on mobile requests w780, not original', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(const TmdbImage(path: '/b.jpg', kind: TmdbImageKind.backdrop)),
    );

    final image = tester.widget<Image>(find.byType(Image));
    final url = (image.image as NetworkImage).url;
    expect(url, contains('/w780/'));
    expect(url, isNot(contains('/original/')));
  });

  testWidgets('TC11: keeps the old image while a new size loads', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(const TmdbImage(path: '/b.jpg', kind: TmdbImageKind.backdrop)),
    );
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.gaplessPlayback, isTrue);
    expect((image.image as NetworkImage).url, contains('/w1280/'));
  });

  testWidgets('TC5: missing path shows the placeholder', (tester) async {
    await tester.pumpWidget(_app(const TmdbImage(path: null)));

    expect(find.byKey(const Key('poster_placeholder')), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('TC6: load error shows the placeholder', (tester) async {
    await tester.pumpWidget(_app(const TmdbImage(path: '/x.jpg')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('poster_placeholder')), findsOneWidget);
  });

  testWidgets('TC8: skeleton shows before the first frame', (tester) async {
    await tester.pumpWidget(_app(const TmdbImage(path: '/x.jpg')));

    expect(find.byType(Skeleton), findsOneWidget);
    expect(find.byKey(const Key('poster_placeholder')), findsNothing);
  });
}
