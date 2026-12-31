import 'package:cinema_app/features/subscriptions/data/mappers/subscription_failure_mapper.dart';
import 'package:cinema_app/features/subscriptions/domain/repositories/subscription_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseSubscriptionRepositoryImpl implements SubscriptionRepository {
  SupabaseSubscriptionRepositoryImpl(
    this._client, {
    this._failures = const SubscriptionFailureMapper(),
  });

  static const _table = 'subscriptions';

  final sb.SupabaseClient _client;
  final SubscriptionFailureMapper _failures;

  @override
  Future<bool> isSubscribed(int titleId) async {
    try {
      final row = await _client
          .from(_table)
          .select('title_id')
          .eq('title_id', titleId)
          .maybeSingle();
      return row != null;
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
  }

  @override
  Future<void> subscribe(int titleId) async {
    try {
      await _client
          .from(_table)
          .upsert(
            {'title_id': titleId},
            onConflict: 'user_id,title_id',
            ignoreDuplicates: true,
          );
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
  }

  @override
  Future<void> unsubscribe(int titleId) async {
    try {
      await _client.from(_table).delete().eq('title_id', titleId);
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
  }
}
