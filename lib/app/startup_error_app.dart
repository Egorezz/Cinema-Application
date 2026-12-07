import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:flutter/material.dart';

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appTitle,
      theme: AppTheme.light(),
      debugShowCheckedModeBanner: false,
      home: const Scaffold(
        body: ErrorView(
          title: AppStrings.startupErrorTitle,
          message: AppStrings.startupErrorMessage,
        ),
      ),
    );
  }
}
