
// lib/main.dart
// NYIKA SOCIAL — Application entry point
// Initialisation Firebase, notifications, appels, cache hors ligne et Supabase.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app_router.dart';
import 'auth/auth_controller.dart';
import 'nav.dart';
import 'supabase/supabase_config.dart';
import 'firebase_options.dart';

import 'services/push_notification_service.dart';
import 'services/chat/call_permission_helper.dart';
import 'presentation/chat/call/global_call_listener.dart';

/// Handler Firebase exécuté en arrière-plan.
/// Il doit rester une fonction de premier niveau.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('[NYIKA] Background message: ${message.messageId}');
  } catch (e) {
    debugPrint('[NYIKA] Firebase background error: $e');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Stockage local : ne bloque jamais le démarrage.
  try {
    await Hive.initFlutter();
    debugPrint('[NYIKA] Hive initialized');
  } catch (e) {
    debugPrint('[NYIKA] Hive initialization failed: $e');
  }

  // 2. Firebase et notifications push.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );

    debugPrint('[NYIKA] Firebase initialized');
  } catch (e) {
    debugPrint('[NYIKA] Firebase initialization deferred: $e');
  }

  // 3. Supabase et authentification.
  try {
    await SupabaseConfig.initialize();
    await AuthController.instance.init();

    debugPrint('[NYIKA] Authentication initialized');
  } catch (e) {
    debugPrint('[NYIKA] Backend initialization deferred: $e');
  }

  // 4. Permissions nécessaires aux appels.
  try {
    await CallPermissionHelper.ensureAtStartup();
  } catch (e) {
    debugPrint('[NYIKA] Call permissions deferred: $e');
  }

  // 5. Application.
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
