import 'package:equatable/equatable.dart';

class EpisodeNavigation extends Equatable {
  const EpisodeNavigation({
    this.titleId,
    this.seasonNumber,
    this.previousId,
    this.nextId,
  });

  static const none = EpisodeNavigation();

  final int? titleId;
  final int? seasonNumber;
  final int? previousId;
  final int? nextId;

  @override
  List<Object?> get props => [titleId, seasonNumber, previousId, nextId];
}
