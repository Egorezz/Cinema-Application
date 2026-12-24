import 'package:cinema_app/core/l10n/about_strings.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/features/about/presentation/about/ui/widgets/about_credits.dart';
import 'package:cinema_app/features/about/presentation/about/ui/widgets/about_credits_list.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const surface = Size(800, 800);
  final firstRole = find.text(AboutCreditsList.credits.first.role);

  Future<void> pumpCredits(
    WidgetTester tester, {
    bool disableAnimations = false,
  }) async {
    tester.view
      ..physicalSize = surface
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(
            size: surface,
            disableAnimations: disableAnimations,
          ),
          child: const Scaffold(
            body: CustomScrollView(
              slivers: [SliverToBoxAdapter(child: AboutCredits())],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  double firstRoleTop(WidgetTester tester) => tester.getTopLeft(firstRole).dy;

  testWidgets('TC5: visible credits roll up and never mention TMDB', (
    tester,
  ) async {
    await pumpCredits(tester);
    final start = firstRoleTop(tester);

    await tester.pump(const Duration(seconds: 1));

    expect(firstRoleTop(tester), moreOrLessEquals(start - 70, epsilon: 1));
    expect(
      find.descendant(
        of: find.byType(AboutCredits),
        matching: find.textContaining('TMDB'),
      ),
      findsNothing,
    );
  });

  testWidgets('TC6: the credits come back from below after rolling out', (
    tester,
  ) async {
    await pumpCredits(tester);
    final blockBottom = tester.getBottomLeft(find.byType(AboutCredits)).dy;
    final lastName = find.text(AboutCreditsList.credits.last.names.last);
    final distanceToRollOut = tester.getBottomLeft(lastName).dy;

    await tester.pump(
      Duration(milliseconds: (distanceToRollOut / 70 * 1000).ceil() + 1000),
    );

    final top = firstRoleTop(tester);
    expect(top, inInclusiveRange(blockBottom - 100, blockBottom));

    await tester.pump(const Duration(seconds: 1));

    expect(firstRoleTop(tester), moreOrLessEquals(top - 70, epsilon: 1));
  });

  testWidgets('TC7: a tap pauses the credits and the next tap resumes them', (
    tester,
  ) async {
    await pumpCredits(tester);
    await tester.pump(const Duration(seconds: 1));

    await tester.tapAt(const Offset(400, 400));
    await tester.pump();
    final paused = firstRoleTop(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(firstRoleTop(tester), paused);

    await tester.tapAt(const Offset(400, 400));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(firstRoleTop(tester), moreOrLessEquals(paused - 70, epsilon: 1));
  });

  testWidgets('TC14: the keyboard pauses and resumes the credits', (
    tester,
  ) async {
    await pumpCredits(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    final paused = firstRoleTop(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(firstRoleTop(tester), paused);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(firstRoleTop(tester), moreOrLessEquals(paused - 70, epsilon: 1));
  });

  testWidgets('TC15: a screen reader gets a named button for the pause', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpCredits(tester);

    final button = find.semantics.byLabel(AboutStrings.pauseCredits);
    expect(button, findsOne);
    expect(
      button.evaluate().single,
      isSemantics(isButton: true, isFocusable: true, hasTapAction: true),
    );

    tester.semantics.tap(button);
    await tester.pump();

    expect(find.semantics.byLabel(AboutStrings.resumeCredits), findsOne);
    semantics.dispose();
  });

  testWidgets('TC8: with animations disabled the credits are static', (
    tester,
  ) async {
    await pumpCredits(tester, disableAnimations: true);

    final block = tester.getRect(find.byType(AboutCredits));
    for (final credit in AboutCreditsList.credits) {
      final role = tester.getRect(find.text(credit.role));
      expect(role.top, greaterThanOrEqualTo(block.top), reason: credit.role);
      expect(role.bottom, lessThanOrEqualTo(block.bottom), reason: credit.role);
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
