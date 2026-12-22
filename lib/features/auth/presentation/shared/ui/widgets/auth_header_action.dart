import 'dart:async';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_failure_message.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_user_initial.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/account_menu_content.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AuthHeaderAction extends StatefulWidget {
  const AuthHeaderAction({super.key});

  @override
  State<AuthHeaderAction> createState() => _AuthHeaderActionState();
}

class _AuthHeaderActionState extends State<AuthHeaderAction> {
  static const double _avatarRadius = 16;
  static const double _guestIconSize = 18;
  static const double _guestBorderWidth = 1.5;
  static const double _menuWidth = 320;
  static const double _menuRadius = 16;

  final _menuController = MenuController();
  bool _signOutRequested = false;

  void _showSignOutFailure(BuildContext context, AuthState state) {
    final failure = state.signOutFailure;
    if (failure == null) return;
    _signOutRequested = false;
    _showSnackBar(context, failure.message);
  }

  void _showSignedOut(BuildContext context, AuthState state) {
    if (!_signOutRequested) return;
    _signOutRequested = false;
    _showSnackBar(context, AuthStrings.signedOut);
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signOut() async {
    final cubit = context.read<AuthCubit>();
    if (cubit.state.user == null) return;
    _signOutRequested = true;
    try {
      await cubit.signOut();
    } on Object {
      _signOutRequested = false;
      rethrow;
    }
    if (cubit.state.signOutFailure != null) _signOutRequested = false;
  }

  void _toggleMenu() {
    if (_menuController.isOpen) {
      _menuController.close();
    } else {
      _menuController.open();
    }
  }

  void _openFrom(VoidCallback close, String location) {
    close();
    context.go(location);
  }

  void _signOutFrom(VoidCallback close) {
    close();
    unawaited(_signOut());
  }

  void _openSheet(String returnTo) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.headerMenu,
      builder: (sheetContext) {
        void close() => Navigator.of(sheetContext).pop();
        return SafeArea(
          child: SingleChildScrollView(
            child: AccountMenuContent(
              onOpen: (location) => _openFrom(close, location),
              onSignOut: () => _signOutFrom(close),
              returnTo: returnTo,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthCubit, AuthUser?>(
      (cubit) => cubit.state.user,
    );
    final isMobile = context.screenSize == ScreenSize.mobile;
    final returnTo = GoRouterState.of(context).uri.toString();
    final avatar = IconButton(
      key: const Key('header_account'),
      tooltip: AuthStrings.accountMenu,
      onPressed: isMobile ? () => _openSheet(returnTo) : _toggleMenu,
      icon: user == null
          ? Container(
              width: _avatarRadius * 2,
              height: _avatarRadius * 2,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                border: Border.fromBorderSide(
                  BorderSide(
                    color: AppColors.onHeaderMuted,
                    width: _guestBorderWidth,
                  ),
                ),
              ),
              child: const Icon(
                Icons.person_outline,
                size: _guestIconSize,
                color: AppColors.onHeader,
              ),
            )
          : CircleAvatar(
              radius: _avatarRadius,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              child: Text(user.initial),
            ),
    );
    final action = isMobile
        ? avatar
        : MenuAnchor(
            controller: _menuController,
            alignmentOffset: const Offset(0, AppSpacing.xs),
            style: const MenuStyle(
              backgroundColor: WidgetStatePropertyAll(AppColors.headerMenu),
              padding: WidgetStatePropertyAll(EdgeInsets.zero),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  side: BorderSide(color: AppColors.headerMenuBorder),
                  borderRadius: BorderRadius.all(Radius.circular(_menuRadius)),
                ),
              ),
            ),
            menuChildren: [
              SizedBox(
                width: _menuWidth,
                child: AccountMenuContent(
                  onOpen: (location) =>
                      _openFrom(_menuController.close, location),
                  onSignOut: () => _signOutFrom(_menuController.close),
                  returnTo: returnTo,
                ),
              ),
            ],
            child: avatar,
          );
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit, AuthState>(
          listenWhen: (previous, current) =>
              current.signOutFailure != null &&
              previous.signOutFailure != current.signOutFailure,
          listener: _showSignOutFailure,
        ),
        BlocListener<AuthCubit, AuthState>(
          listenWhen: (previous, current) =>
              previous.user != null && current.user == null,
          listener: _showSignedOut,
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.s),
        child: action,
      ),
    );
  }
}
