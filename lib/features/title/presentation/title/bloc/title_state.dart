import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:equatable/equatable.dart';

enum TitleStatus { loading, success, notFound, failure }

class TitleState extends Equatable {
  const TitleState({
    this.status = TitleStatus.loading,
    this.details,
    this.failure,
  });

  final TitleStatus status;
  final TitleDetails? details;
  final TitleFailure? failure;

  @override
  List<Object?> get props => [status, details, failure];
}
