import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

class AuthFormLayout extends StatelessWidget {
  const AuthFormLayout({required this._title, required this._child, super.key});

  static const double _maxFormWidth = 400;

  final String _title;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const AppSliverHeader(),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: ContentContainer(
                maxWidth: _maxFormWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _title,
                        style: Theme.of(context).textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.l),
                      _child,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
