import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:material_ui/material_ui.dart';

class PasswordField extends StatefulWidget {
  const PasswordField({
    required this._controller,
    required this._label,
    required this._validator,
    super.key,
    this._autofillHint,
    this._formFieldKey,
    this._enabled = true,
    this._errorText,
    this._textInputAction = TextInputAction.next,
    this._onSubmitted,
  });

  final TextEditingController _controller;
  final String _label;
  final FormFieldValidator<String> _validator;
  final String? _autofillHint;
  final GlobalKey<FormFieldState<String>>? _formFieldKey;
  final bool _enabled;
  final String? _errorText;
  final TextInputAction _textInputAction;
  final VoidCallback? _onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  final FocusNode _focusNode = FocusNode();
  bool _obscured = true;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _toggleObscured() {
    if (!_focusNode.hasFocus) {
      setState(() => _obscured = !_obscured);
      return;
    }
    final selection = widget._controller.selection;
    _focusNode.unfocus();
    setState(() => _obscured = !_obscured);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusNode.requestFocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget._controller.selection = selection;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final onSubmitted = widget._onSubmitted;
    final autofillHint = widget._autofillHint;
    return TextFormField(
      key: widget._formFieldKey,
      controller: widget._controller,
      focusNode: _focusNode,
      enabled: widget._enabled,
      obscureText: _obscured,
      autofillHints: autofillHint == null ? null : [autofillHint],
      textInputAction: widget._textInputAction,
      validator: widget._validator,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      decoration: InputDecoration(
        labelText: widget._label,
        errorText: widget._errorText,
        errorMaxLines: 2,
        suffixIcon: IconButton(
          tooltip: _obscured
              ? AuthStrings.showPassword
              : AuthStrings.hidePassword,
          icon: Icon(_obscured ? Icons.visibility : Icons.visibility_off),
          onPressed: _toggleObscured,
        ),
      ),
    );
  }
}
