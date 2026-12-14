import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_validators.dart';
import 'package:material_ui/material_ui.dart';

class EmailField extends StatelessWidget {
  const EmailField({
    required this._controller,
    super.key,
    this._enabled = true,
    this._errorText,
    this._textInputAction = TextInputAction.next,
    this._onSubmitted,
  });

  final TextEditingController _controller;
  final bool _enabled;
  final String? _errorText;
  final TextInputAction _textInputAction;
  final VoidCallback? _onSubmitted;

  @override
  Widget build(BuildContext context) {
    final onSubmitted = _onSubmitted;
    return TextFormField(
      controller: _controller,
      enabled: _enabled,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      textInputAction: _textInputAction,
      validator: AuthValidators.email,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      decoration: InputDecoration(
        labelText: AuthStrings.emailLabel,
        errorText: _errorText,
        errorMaxLines: 2,
      ),
    );
  }
}
