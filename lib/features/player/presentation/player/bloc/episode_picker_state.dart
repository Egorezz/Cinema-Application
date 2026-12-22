import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:equatable/equatable.dart';

enum EpisodePickerStatus { loading, success, failure }

class EpisodePickerState extends Equatable {
  const EpisodePickerState({
    this.isOpen = false,
    this.status = EpisodePickerStatus.loading,
    this.seasonNumbers = const [],
    this.selectedSeason,
    this.episodes = const [],
    this.failure,
  });

  final bool isOpen;
  final EpisodePickerStatus status;
  final List<int> seasonNumbers;
  final int? selectedSeason;
  final List<Episode> episodes;
  final TitleFailure? failure;

  @override
  List<Object?> get props => [
    isOpen,
    status,
    seasonNumbers,
    selectedSeason,
    episodes,
    failure,
  ];
}
