import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_user_initial.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/account_menu.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/guest_account_menu.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class AccountMenuContent extends StatelessWidget {
  const AccountMenuContent({
    required this._onOpen,
    required this._onSignOut,
    required this._returnTo,
    super.key,
  });

  final ValueChanged<String> _onOpen;
  final VoidCallback _onSignOut;
  final String _returnTo;

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthCubit, AuthUser?>(
      (cubit) => cubit.state.user,
    );
    if (user == null) {
      return GuestAccountMenu(onOpen: _onOpen, returnTo: _returnTo);
    }
    return AccountMenu(
      email: user.email,
      initial: user.initial,
      onOpen: _onOpen,
      onSignOut: _onSignOut,
    );
  }
}
