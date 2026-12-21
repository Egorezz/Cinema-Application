import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

class TitleShareButton extends StatelessWidget {
  const TitleShareButton({required this._onPressed, super.key});

  final VoidCallback? _onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      key: const Key('title_share_button'),
      tooltip: TitleStrings.share,
      onPressed: _onPressed,
      style: IconButton.styleFrom(
        foregroundColor: AppColors.onHeader,
        disabledForegroundColor: AppColors.onHeader.withValues(alpha: 0.4),
        side: BorderSide(color: AppColors.onHeader.withValues(alpha: 0.6)),
      ),
      icon: const Icon(Icons.share_outlined),
    );
  }
}
