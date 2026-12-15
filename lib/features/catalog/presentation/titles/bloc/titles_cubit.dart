import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_titles_page.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TitlesCubit extends Cubit<TitlesState> {
  TitlesCubit({required this._getTitlesPage, this._pageSize = 24})
    : super(const TitlesState());

  final GetTitlesPage _getTitlesPage;
  final int _pageSize;
  TitleType? _type;

  Future<void> load({TitleType? type}) async {
    _type = type;
    emit(const TitlesState());
    final List<HomeTitle> page;
    try {
      page = await _getTitlesPage(offset: 0, limit: _pageSize, type: type);
    } on CatalogFailure catch (failure) {
      if (isClosed) return;
      emit(TitlesState(status: TitlesStatus.failure, failure: failure));
      return;
    }
    if (isClosed) return;
    emit(
      TitlesState(
        status: TitlesStatus.success,
        items: _append(const [], page),
        nextOffset: page.length,
        hasMore: page.length == _pageSize,
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.canLoadMore) return;
    final offset = state.nextOffset;
    emit(state.copyWith(isLoadingMore: true));
    final List<HomeTitle> page;
    try {
      page = await _getTitlesPage(
        offset: offset,
        limit: _pageSize,
        type: _type,
      );
    } on CatalogFailure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(isLoadingMore: false, loadMoreFailure: () => failure),
      );
      return;
    }
    if (isClosed) return;
    emit(
      state.copyWith(
        isLoadingMore: false,
        nextOffset: offset + page.length,
        hasMore: page.length == _pageSize,
        items: _append(state.items, page),
      ),
    );
  }

  Future<void> retry() async {
    if (state.status == TitlesStatus.failure) {
      await load(type: _type);
      return;
    }
    if (state.loadMoreFailure == null) return;
    emit(state.copyWith(loadMoreFailure: () => null));
    await loadMore();
  }

  List<HomeTitle> _append(List<HomeTitle> items, List<HomeTitle> page) {
    final seenIds = {for (final item in items) item.id};
    return [...items, ...page.where((title) => seenIds.add(title.id))];
  }
}
