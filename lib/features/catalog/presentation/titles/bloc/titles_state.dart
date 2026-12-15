import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:equatable/equatable.dart';

enum TitlesStatus { loading, success, failure }

class TitlesState extends Equatable {
  const TitlesState({
    this.status = TitlesStatus.loading,
    this.items = const [],
    this.nextOffset = 0,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.failure,
    this.loadMoreFailure,
  });

  final TitlesStatus status;
  final List<HomeTitle> items;
  final int nextOffset;
  final bool hasMore;
  final bool isLoadingMore;
  final CatalogFailure? failure;
  final CatalogFailure? loadMoreFailure;

  bool get canLoadMore =>
      status == TitlesStatus.success &&
      hasMore &&
      !isLoadingMore &&
      loadMoreFailure == null;

  TitlesState copyWith({
    TitlesStatus? status,
    List<HomeTitle>? items,
    int? nextOffset,
    bool? hasMore,
    bool? isLoadingMore,
    CatalogFailure? Function()? failure,
    CatalogFailure? Function()? loadMoreFailure,
  }) => TitlesState(
    status: status ?? this.status,
    items: items ?? this.items,
    nextOffset: nextOffset ?? this.nextOffset,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    failure: failure == null ? this.failure : failure(),
    loadMoreFailure: loadMoreFailure == null
        ? this.loadMoreFailure
        : loadMoreFailure(),
  );

  @override
  List<Object?> get props => [
    status,
    items,
    nextOffset,
    hasMore,
    isLoadingMore,
    failure,
    loadMoreFailure,
  ];
}
