import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/cubit/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(_stateOf(_repository.currentUser)) {
    _subscription = _repository.authStateChanges().listen(
      (user) => emit(_stateOf(user)),
      onError: addError,
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<AuthUser?> _subscription;

  Future<void> signOut() => _repository.signOut();

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }

  static AuthState _stateOf(AuthUser? user) => user == null
      ? const AuthState.unauthenticated()
      : AuthState.authenticated(user);
}
