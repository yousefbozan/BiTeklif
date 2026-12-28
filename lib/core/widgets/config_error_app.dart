import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_state_view.dart';

/// Shown instead of the app when it cannot start, so a build without
/// `--dart-define` values ends in an explanation rather than a crash.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key, required this.problem, this.onRetry});

  final String problem;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'King Auto',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: AppStateView(
            icon: Icons.settings_suggest_outlined,
            title: 'Uygulama başlatılamadı',
            description: '$problem\n\nBu sürüm doğru yapılandırılmamış. '
                'Lütfen uygulamayı güncelleyin veya destek ekibine bildirin.',
            actionLabel: onRetry == null ? null : 'Tekrar Dene',
            onAction: onRetry,
          ),
        ),
      ),
    );
  }
}
