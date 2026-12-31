/// Entry point for Azure Peak — Dao of Nine Heavens (Desktop & Android / Samsung A17).
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme/app_theme.dart';
import 'ui/screens/game_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Clean dark edge-to-edge system chrome for AMOLED Android phones (e.g. Galaxy A17).
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.bgSurface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const _AzurePeakRoot());
}

class _AzurePeakRoot extends StatelessWidget {
  const _AzurePeakRoot();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Azure Peak — Dao of Nine Heavens',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      home: const AzurePeakApp(),
    );
  }
}
