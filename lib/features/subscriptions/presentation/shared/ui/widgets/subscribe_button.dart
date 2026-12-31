import 'package:cinema_app/core/l10n/subscription_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

class SubscribeButton extends StatelessWidget {
  const SubscribeButton({
    required this._isSubscribed,
    required this._onPressed,
    super.key,
    this._label,
  });

  static const _iconSize = 18.0;

  final bool _isSubscribed;
  final VoidCallback? _onPressed;
  final String? _label;

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton.icon(
      key: const Key('subscribe_button'),
      onPressed: _onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.onHeader,
        disabledForegroundColor: AppColors.onHeader,
        side: BorderSide(color: AppColors.onHeader.withValues(alpha: 0.6)),
      ),
      icon: Icon(
        _isSubscribed ? Icons.notifications_active : Icons.notifications_none,
        size: _iconSize,
      ),
      label: Text(
        _label ??
            (_isSubscribed
                ? SubscriptionStrings.subscribed
                : SubscriptionStrings.subscribe),
      ),
    );
    if (!_isSubscribed || _label != null) return button;
    return Tooltip(message: SubscriptionStrings.unsubscribe, child: button);
  }
}
