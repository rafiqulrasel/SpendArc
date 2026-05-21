import 'package:flutter/material.dart';
import 'injection.dart';
import 'core/navigation/app_router.dart';
import 'core/services/background_sync_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  await BackgroundSyncManager.initialize();
  await BackgroundSyncManager.schedulePeriodicSync();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF3B82F6),
          surface: Color(0xFF1E293B),
        ),
      ),
      routerConfig: AppRouter.router,
    );
  }
}