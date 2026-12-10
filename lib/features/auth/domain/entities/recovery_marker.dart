import 'package:equatable/equatable.dart';

class RecoveryMarker extends Equatable {
  const RecoveryMarker({required this.userId, required this.startedAt});

  static const ttl = Duration(minutes: 5);

  final String userId;

  final DateTime startedAt;

  bool isExpiredAt(DateTime now) =>
      startedAt.isAfter(now) || now.difference(startedAt) > ttl;

  @override
  List<Object?> get props => [userId, startedAt];
}
