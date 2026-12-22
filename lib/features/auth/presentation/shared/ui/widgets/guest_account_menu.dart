import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/account_menu_text.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/account_menu_item.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/account_menu_secondary_button.dart';
import 'package:material_ui/material_ui.dart';

class GuestAccountMenu extends StatelessWidget {
  const GuestAccountMenu({
    required this._onOpen,
    required this._returnTo,
    super.key,
  });

  final ValueChanged<String> _onOpen;
  final String _returnTo;

  static const double _avatarSize = 48;
  static const double _buttonHeight = 40;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.m),
          child: Row(
            children: [
              Container(
                width: _avatarSize,
                height: _avatarSize,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.headerMenuRaised,
                  border: Border.fromBorderSide(
                    BorderSide(color: AppColors.headerMenuBorder),
                  ),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppColors.onHeaderMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.s + AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AuthStrings.notSignedIn,
                      style: textTheme.accountMenuLabel?.copyWith(
                        color: AppColors.onHeader,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs / 2),
                    Text(
                      AuthStrings.signInHint,
                      style: textTheme.accountMenuHint,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.m,
            0,
            AppSpacing.m,
            AppSpacing.m,
          ),
          child: SizedBox(
            height: _buttonHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AppButton.primary(
                    key: const Key('account_login'),
                    label: AuthStrings.loginButton,
                    onPressed: () =>
                        _onOpen(AppRoutes.login.withReturnTo(_returnTo)),
                    expand: true,
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: AccountMenuSecondaryButton(
                    key: const Key('account_register'),
                    label: AuthStrings.registerShort,
                    onPressed: () =>
                        _onOpen(AppRoutes.register.withReturnTo(_returnTo)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.headerMenuBorder),
        AccountMenuItem.regular(
          key: const Key('account_about'),
          icon: Icons.info_outline,
          label: AppStrings.aboutLink,
          onTap: () => _onOpen(AppRoutes.about),
        ),
      ],
    );
  }
}
