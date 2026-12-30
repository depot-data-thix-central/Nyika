import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app_router.dart';
import 'auth/auth_controller.dart';
import 'nav.dart';
import 'supabase/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation locale : l'application doit pouvoir démarrer hors ligne.
  try {
    await Hive.initFlutter();
  } catch (e) {
    debugPrint('[NYIKA] Hive initialization: $e');
  }

  // Backend : une indisponibilité ne doit pas empêcher le démarrage.
  try {
    await SupabaseConfig.initialize();
    await AuthController.instance.init();
  } catch (e) {
    debugPrint('[NYIKA] Backend initialization deferred: $e');
  }

  runApp(
    const ProviderScope(
      child: NyikaSocialApp(),
    ),
  );
}

class NyikaSocialApp extends StatefulWidget {
  const NyikaSocialApp({super.key});

  @override
  State<NyikaSocialApp> createState() => _NyikaSocialAppState();
}

class _NyikaSocialAppState extends State<NyikaSocialApp> {
  late final router = AppRouter.create(
    navigatorKey: rootNavigatorKey,
  );

  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'NYIKA SOCIAL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF123D70),
          brightness: Brightness.light,
        ),
      ),
      routerConfig: router,
    );
  }
}
