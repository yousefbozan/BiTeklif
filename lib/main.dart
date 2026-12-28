import 'package:flutter/material.dart';
import 'package:king_auto/core/router/app_router.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/core/theme/app_theme.dart';
import 'package:king_auto/core/widgets/config_error_app.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await startApp();
}

Future<void> startApp() async {
  final problem = SupabaseConfig.problem;
  if (problem != null) {
    runApp(ConfigErrorApp(problem: problem));
    return;
  }
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.key,
    );
  } catch (_) {
    runApp(const ConfigErrorApp(
      problem: 'Sunucu bağlantısı hazırlanamadı.',
      onRetry: startApp,
    ));
    return;
  }
  runApp(const KingAutoApp());
}

class KingAutoApp extends StatelessWidget {
  const KingAutoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'King Auto',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}
