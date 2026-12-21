import 'package:equatable/equatable.dart';

enum TitleShareStatus { idle, sharing, shared, copied, cancelled, failed }

class TitleShareState extends Equatable {
  const TitleShareState({this.status = TitleShareStatus.idle});

  final TitleShareStatus status;

  @override
  List<Object?> get props => [status];
}
