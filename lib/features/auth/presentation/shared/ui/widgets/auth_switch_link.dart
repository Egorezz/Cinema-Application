import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    required this._prompt,
    required this._label,
    required this._linkKey,
    required this._onPressed,
    super.key,
  });

  final String _prompt;
  final String _label;
  final Key _linkKey;
  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(_prompt),
        AppButton.text(key: _linkKey, label: _label, onPressed: _onPressed),
      ],
    );
  }
}
