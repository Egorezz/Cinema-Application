import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, this._details});

  final String? _details;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appTitle,
      theme: AppTheme.light(),
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: ErrorView(
          title: AppStrings.startupErrorTitle,
          message: _details ?? AppStrings.startupErrorMessage,
        ),
      ),
    );
  }
}
