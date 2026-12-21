import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:equatable/equatable.dart';

enum EpisodesStatus { loading, success, failure }

class EpisodesState extends Equatable {
  const EpisodesState({
    this.status = EpisodesStatus.loading,
    this.episodes = const [],
    this.failure,
  });

  final EpisodesStatus status;
  final List<Episode> episodes;
  final TitleFailure? failure;

  @override
  List<Object?> get props => [status, episodes, failure];
}
