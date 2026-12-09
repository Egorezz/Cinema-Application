import 'dart:developer';

import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class UpdatePassword {
  const UpdatePassword({required this._repository});

  final AuthRepository _repository;

  Future<void> call({required String password}) async {
    await _repository.updatePassword(password: password);
    try {
      await _repository.signOutEverywhere();
    } on Object catch (error, stackTrace) {
      log(
        'global sign out after password change failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
