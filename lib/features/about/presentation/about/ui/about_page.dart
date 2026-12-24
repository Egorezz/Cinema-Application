import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/about/presentation/about/ui/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      key: Key('about_page'),
      backgroundColor: AppColors.header,
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(),
          SliverToBoxAdapter(child: AboutHero()),
          SliverToBoxAdapter(child: AboutCredits()),
          SliverToBoxAdapter(child: TmdbAttribution()),
        ],
      ),
    );
  }
}
