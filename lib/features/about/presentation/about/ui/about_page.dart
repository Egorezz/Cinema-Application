import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/about/presentation/about/ui/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key, this._headerActions = const []});

  final List<Widget> _headerActions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('about_page'),
      backgroundColor: AppColors.header,
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(actions: _headerActions),
          const SliverToBoxAdapter(child: AboutHero()),
          const SliverToBoxAdapter(child: AboutCredits()),
          const SliverToBoxAdapter(child: TmdbAttribution()),
        ],
      ),
    );
  }
}
