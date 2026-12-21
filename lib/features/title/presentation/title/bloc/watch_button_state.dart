import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:equatable/equatable.dart';

enum WatchButtonStatus { loading, success, failure }

class WatchButtonState extends Equatable {
  const WatchButtonState({
    this.status = WatchButtonStatus.loading,
    this.target,
  });

  final WatchButtonStatus status;
  final WatchTarget? target;

  @override
  List<Object?> get props => [status, target];
}
