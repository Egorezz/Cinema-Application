import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_seek_preview.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final frame in [SeekPreviewFrame.loading, SeekPreviewFrame.ready]) {
    testWidgets('TC251: ${frame.name} draws a red border above the frame', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Center(
            child: PlayerSeekPreview(
              position: const Duration(seconds: 65),
              frame: frame,
              viewType: 'fake-seek-preview',
              viewParams: 'fake-seek-preview-0',
            ),
          ),
        ),
      );

      final box = tester.widget<DecoratedBox>(
        find.byKey(const Key('player_seek_preview_frame')),
      );
      expect(box.position, DecorationPosition.foreground);
      expect(
        (box.decoration as BoxDecoration).border,
        Border.all(color: AppColors.accent, width: 2),
      );
    });
  }

  for (final (frame, hasFrameBox, hasPlaceholder) in const [
    (SeekPreviewFrame.loading, true, true),
    (SeekPreviewFrame.ready, true, false),
    (SeekPreviewFrame.unavailable, false, false),
  ]) {
    testWidgets('TC236: ${frame.name} shows the time, frame box: '
        '$hasFrameBox, placeholder: $hasPlaceholder', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Center(
            child: PlayerSeekPreview(
              position: const Duration(seconds: 65),
              frame: frame,
              viewType: 'fake-seek-preview',
              viewParams: 'fake-seek-preview-0',
            ),
          ),
        ),
      );

      Matcher present({required bool expected}) =>
          expected ? findsOneWidget : findsNothing;
      expect(find.text('1:05'), findsOneWidget);
      expect(
        find.byKey(const Key('player_seek_preview_frame')),
        present(expected: hasFrameBox),
      );
      expect(find.byType(PlayerSurface), present(expected: hasFrameBox));
      expect(
        find.byKey(const Key('player_seek_preview_placeholder')),
        present(expected: hasPlaceholder),
      );
    });
  }
}
