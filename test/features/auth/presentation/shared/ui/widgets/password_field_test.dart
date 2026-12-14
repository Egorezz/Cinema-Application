import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/password_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('TC41: toggling the eye on a focused field refocuses it without '
      'updateConfig and keeps the cursor', (tester) async {
    final controller = TextEditingController(text: 'abcd');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PasswordField(
            controller: controller,
            label: AuthStrings.passwordLabel,
            validator: (_) => null,
            autofillHint: AutofillHints.password,
          ),
        ),
      ),
    );
    await tester.showKeyboard(find.byType(EditableText));
    controller.selection = const TextSelection.collapsed(offset: 2);
    await tester.pump();
    tester.testTextInput.log.clear();

    await tester.tap(find.byTooltip(AuthStrings.showPassword));
    await tester.pumpAndSettle();

    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.obscureText, isFalse);
    expect(editable.focusNode.hasFocus, isTrue);
    expect(controller.selection, const TextSelection.collapsed(offset: 2));
    expect(
      tester.testTextInput.log.map((call) => call.method),
      isNot(contains('TextInput.updateConfig')),
    );
  });
}
