import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable implements Exception {
  const Failure();

  @override
  List<Object?> get props => const [];
}
