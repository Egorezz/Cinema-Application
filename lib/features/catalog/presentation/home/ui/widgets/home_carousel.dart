import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/home_carousel_item.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

class HomeCarousel extends StatefulWidget {
  const HomeCarousel({required this._title, required this._items, super.key});

  static const double _mobileItemWidth = 120;
  static const double _tabletItemWidth = 150;
  static const double _desktopItemWidth = 180;
  static const double itemSpacing = AppSpacing.m;

  static double itemWidthOf(BuildContext context) =>
      switch (context.screenSize) {
        ScreenSize.mobile => _mobileItemWidth,
        ScreenSize.tablet => _tabletItemWidth,
        ScreenSize.desktop => _desktopItemWidth,
      };

  static double posterHeightOf(BuildContext context) =>
      itemWidthOf(context) * 3 / 2;

  static double listHeightOf(BuildContext context) =>
      posterHeightOf(context) + PosterCard.textAreaHeightOf(context);

  final String _title;
  final List<HomeCarouselItem> _items;

  @override
  State<HomeCarousel> createState() => _HomeCarouselState();
}

class _HomeCarouselState extends State<HomeCarousel> {
  static const Duration _scrollDuration = Duration(milliseconds: 300);
  static const double _scrollFraction = 0.8;

  final ScrollController _controller = ScrollController();
  bool _hasOverflow = false;
  bool _canScrollBack = false;
  bool _canScrollForward = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateArrows);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateArrows() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final hasOverflow = position.maxScrollExtent > 0;
    final canScrollBack = position.pixels > 0;
    final canScrollForward = position.pixels < position.maxScrollExtent;
    if (hasOverflow == _hasOverflow &&
        canScrollBack == _canScrollBack &&
        canScrollForward == _canScrollForward) {
      return;
    }
    setState(() {
      _hasOverflow = hasOverflow;
      _canScrollBack = canScrollBack;
      _canScrollForward = canScrollForward;
    });
  }

  void _scrollBy(double direction) {
    final position = _controller.position;
    final target =
        (position.pixels +
                direction * position.viewportDimension * _scrollFraction)
            .clamp(0.0, position.maxScrollExtent);
    _controller.animateTo(
      target,
      duration: _scrollDuration,
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final itemWidth = HomeCarousel.itemWidthOf(context);
    final showArrows = context.screenSize == ScreenSize.desktop && _hasOverflow;
    final items = widget._items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget._title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (showArrows) ...[
              IconButton(
                key: const Key('carousel_prev'),
                tooltip: CatalogStrings.scrollBack,
                visualDensity: VisualDensity.compact,
                color: AppColors.primary,
                disabledColor: AppColors.border,
                icon: const Icon(Icons.chevron_left),
                onPressed: _canScrollBack ? () => _scrollBy(-1) : null,
              ),
              IconButton(
                key: const Key('carousel_next'),
                tooltip: CatalogStrings.scrollForward,
                visualDensity: VisualDensity.compact,
                color: AppColors.primary,
                disabledColor: AppColors.border,
                icon: const Icon(Icons.chevron_right),
                onPressed: _canScrollForward ? () => _scrollBy(1) : null,
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.s),
        SizedBox(
          height: HomeCarousel.listHeightOf(context),
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: const {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
                PointerDeviceKind.stylus,
              },
            ),
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                _updateArrows();
                return false;
              },
              child: ListView.separated(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: HomeCarousel.itemSpacing),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return SizedBox(
                    width: itemWidth,
                    child: PosterCard(
                      key: item.key,
                      title: item.title,
                      posterPath: item.posterPath,
                      subtitle: item.subtitle,
                      onTap: item.onTap,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
