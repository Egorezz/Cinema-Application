import 'package:cinema_app/core/errors/failure.dart';
import 'package:cinema_app/core/errors/network_failure.dart';
import 'package:cinema_app/core/ui/widgets/error_view.dart';
import 'package:cinema_app/core/ui/widgets/offline_view.dart';
import 'package:flutter/widgets.dart';

class FailureView extends StatelessWidget {
  const FailureView({required this._failure, super.key, this._onRetry});

  final Failure _failure;
  final VoidCallback? _onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (_failure) {
      NetworkFailure() => OfflineView(onRetry: _onRetry),
      _ => ErrorView(message: _failure.message, onRetry: _onRetry),
    };
  }
}
