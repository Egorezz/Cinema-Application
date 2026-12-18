import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_season_menu.dart';
import 'package:material_ui/material_ui.dart';

class TitleSeasonPicker extends StatefulWidget {
  const TitleSeasonPicker({
    required this._seasonNumbers,
    required this._selected,
    required this._onSelected,
    super.key,
  });

  static const maxTabs = 6;

  final List<int> _seasonNumbers;
  final int _selected;
  final ValueChanged<int> _onSelected;

  @override
  State<TitleSeasonPicker> createState() => _TitleSeasonPickerState();
}

class _TitleSeasonPickerState extends State<TitleSeasonPicker>
    with TickerProviderStateMixin {
  TabController? _controller;

  bool get _usesTabs =>
      widget._seasonNumbers.length <= TitleSeasonPicker.maxTabs;

  int get _selectedIndex {
    final index = widget._seasonNumbers.indexOf(widget._selected);
    return index < 0 ? 0 : index;
  }

  @override
  void initState() {
    super.initState();
    _controller = _createController();
  }

  @override
  void didUpdateWidget(TitleSeasonPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controller = _controller;
    if (widget._seasonNumbers.length != oldWidget._seasonNumbers.length) {
      controller?.dispose();
      _controller = _createController();
      return;
    }
    if (controller != null && controller.index != _selectedIndex) {
      controller.animateTo(_selectedIndex);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  TabController? _createController() => _usesTabs
      ? TabController(
          length: widget._seasonNumbers.length,
          initialIndex: _selectedIndex,
          vsync: this,
        )
      : null;

  void _select(int? season) {
    if (season == null || season == widget._selected) return;
    widget._onSelected(season);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller != null) {
      return TabBar(
        controller: controller,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        onTap: (index) => _select(widget._seasonNumbers[index]),
        tabs: [
          for (final season in widget._seasonNumbers)
            Tab(
              key: Key('season_tab_$season'),
              text: TitleStrings.season(season),
            ),
        ],
      );
    }
    return TitleSeasonMenu(
      key: const Key('season_dropdown'),
      seasonNumbers: widget._seasonNumbers,
      selected: widget._selected,
      onSelected: _select,
    );
  }
}
