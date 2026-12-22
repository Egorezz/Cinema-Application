import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/account_menu_text.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/account_menu_item.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/account_menu_tile.dart';
import 'package:material_ui/material_ui.dart';

class AccountMenu extends StatelessWidget {
  const AccountMenu({
    required this._email,
    required this._initial,
    required this._onOpen,
    required this._onSignOut,
    super.key,
  });

  final String? _email;
  final String _initial;
  final ValueChanged<String> _onOpen;
  final VoidCallback _onSignOut;

  static const double _avatarRadius = 24;
  static const double _tilesPadding = 12;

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
              CircleAvatar(
                radius: _avatarRadius,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                child: Text(
                  _initial,
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s + AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AuthStrings.signedInAs,
                      style: textTheme.accountMenuHint,
                    ),
                    const SizedBox(height: AppSpacing.xs / 2),
                    Text(
                      _email ?? '',
                      key: const Key('header_email'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.onHeader,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            _tilesPadding,
            0,
            _tilesPadding,
            AppSpacing.s,
          ),
          child: Row(
            children: [
              Expanded(
                child: AccountMenuTile(
                  key: const Key('account_subscriptions'),
                  icon: Icons.notifications_none,
                  label: AppStrings.subscriptionsTitle,
                  onTap: () => _onOpen(AppRoutes.subscriptions),
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: AccountMenuTile(
                  key: const Key('account_profile'),
                  icon: Icons.person_outline,
                  label: AppStrings.profileTitle,
                  onTap: () => _onOpen(AppRoutes.profile),
                ),
              ),
            ],
          ),
        ),
        AccountMenuItem.regular(
          key: const Key('account_about'),
          icon: Icons.info_outline,
          label: AppStrings.aboutLink,
          onTap: () => _onOpen(AppRoutes.about),
        ),
        const Divider(height: 1, color: AppColors.headerMenuBorder),
        AccountMenuItem.danger(
          key: const Key('header_logout'),
          icon: Icons.logout,
          label: AuthStrings.logoutButton,
          onTap: _onSignOut,
        ),
      ],
    );
  }
}
