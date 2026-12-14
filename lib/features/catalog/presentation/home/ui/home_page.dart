import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this._headerActions = const []});

  final List<Widget> _headerActions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('home_page'),
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(actions: _headerActions),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: ContentContainer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppStrings.appTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    AppButton.text(
                      label: AppStrings.aboutLink,
                      onPressed: () => context.go(AppRoutes.about),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
