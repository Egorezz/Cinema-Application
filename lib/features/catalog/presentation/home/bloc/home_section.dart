import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:equatable/equatable.dart';

sealed class HomeSection<T> extends Equatable {
  const HomeSection();

  @override
  List<Object?> get props => const [];
}

final class HomeSectionIdle<T> extends HomeSection<T> {
  const HomeSectionIdle();
}

final class HomeSectionLoading<T> extends HomeSection<T> {
  const HomeSectionLoading();
}

final class HomeSectionLoaded<T> extends HomeSection<T> {
  const HomeSectionLoaded(this.items);

  final List<T> items;

  @override
  List<Object?> get props => [items];
}

final class HomeSectionFailed<T> extends HomeSection<T> {
  const HomeSectionFailed(this.failure);

  final CatalogFailure failure;

  @override
  List<Object?> get props => [failure];
}
