import 'package:cinema_app/core/l10n/ui_kit_strings.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class StatesDemo extends StatelessWidget {
  const StatesDemo({super.key});

  static const double _height = 320;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.l,
      children: [
        SizedBox(
          height: _height,
          child: EmptyView(
            message: UiKitStrings.emptyMessage,
            actionLabel: UiKitStrings.resetFilters,
            onAction: () {},
          ),
        ),
        SizedBox(
          height: _height,
          child: OfflineView(onRetry: () {}),
        ),
        SizedBox(
          height: _height,
          child: ErrorView(message: UiKitStrings.errorMessage, onRetry: () {}),
        ),
      ],
    );
  }
}
