import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/app_section_links.dart';
import 'package:cinema_app/core/ui/widgets/home_logo_link.dart';
import 'package:material_ui/material_ui.dart';

/// App header as a sliver. Without `actions` it hides on scroll down and
/// returns on any scroll up (floating + snap); with actions it is pinned.
/// Colors come from `AppTheme.appBarTheme`.
class AppSliverHeader extends StatelessWidget {
  const AppSliverHeader({
    super.key,
    this._title,
    this._actions = const [],
    this._pinned,
    this._leading,
    this._showSections = false,
  });

  /// Defaults to [HomeLogoLink].
  final Widget? _title;
  final List<Widget> _actions;

  /// Defaults to `actions.isNotEmpty`.
  final bool? _pinned;
  final Widget? _leading;
  final bool _showSections;

  bool get _isPinned => _pinned ?? _actions.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final withSections =
        _showSections && context.screenSize != ScreenSize.mobile;
    return SliverAppBar(
      key: const Key('app_sliver_header'),
      pinned: _isPinned,
      floating: !_isPinned,
      snap: !_isPinned,
      title:
          _title ??
          (withSections
              ? const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HomeLogoLink(),
                    SizedBox(width: AppSpacing.l),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: AppSectionLinks(),
                      ),
                    ),
                  ],
                )
              : const HomeLogoLink()),
      leading: _leading,
      actions: _actions,
    );
  }
}
