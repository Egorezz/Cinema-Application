import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_section.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/home_carousel_item.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/home_carousel.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/home_carousel_skeleton.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/home_row_error.dart';
import 'package:flutter/widgets.dart';

class HomeSectionRow<T> extends StatelessWidget {
  const HomeSectionRow({
    required this._section,
    required this._title,
    required this._toItem,
    required this._onRetry,
    super.key,
  });

  final HomeSection<T>? _section;
  final String _title;
  final HomeCarouselItem Function(T item) _toItem;
  final VoidCallback _onRetry;

  @override
  Widget build(BuildContext context) {
    final row = switch (_section) {
      null ||
      HomeSectionIdle<T>() ||
      HomeSectionLoading<T>() => HomeCarouselSkeleton(title: _title),
      HomeSectionLoaded<T>(:final items) when items.isEmpty => null,
      HomeSectionLoaded<T>(:final items) => HomeCarousel(
        title: _title,
        items: [for (final item in items) _toItem(item)],
      ),
      HomeSectionFailed<T>(:final failure) => HomeRowError(
        title: _title,
        failure: failure,
        onRetry: _onRetry,
      ),
    };
    if (row == null) return const SizedBox.shrink();
    return ContentContainer(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.l),
        child: row,
      ),
    );
  }
}
