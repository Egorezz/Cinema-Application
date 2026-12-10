import 'package:equatable/equatable.dart';

class RecoveryMarker extends Equatable {
  const RecoveryMarker({
    required this.tabId,
    required this.startedAt,
    this.userId,
    this.kept = false,
  });

  static const ttl = Duration(minutes: 5);

  final String? userId;

  final String tabId;

  final DateTime startedAt;

  final bool kept;

  bool get isPending => userId == null;

  bool isExpiredAt(DateTime now) =>
      startedAt.isAfter(now) || now.difference(startedAt) > ttl;

  RecoveryMarker copyWith({String? userId, bool? kept}) => RecoveryMarker(
    tabId: tabId,
    startedAt: startedAt,
    userId: userId ?? this.userId,
    kept: kept ?? this.kept,
  );

  @override
  List<Object?> get props => [userId, tabId, startedAt, kept];
}
