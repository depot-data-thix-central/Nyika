// lib/main.dart
// NYIKA SOCIAL — Firebase, Supabase, notifications et appels.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app_router.dart';
import 'nav.dart';
import 'firebase_options.dart';
import 'auth/auth_controller.dart';
import 'supabase/supabase_config.dart';

import 'services/push_notification_service.dart';
import 'services/notifications/app_badge_sync_service.dart';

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

  try {
    await Hive.initFlutter();
    debugPrint('[NYIKA] Hive initialized');
  } catch (e) {
    debugPrint('[NYIKA] Hive: $e');
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );

    debugPrint('[NYIKA] Firebase initialized');
  } catch (e) {
    debugPrint('[NYIKA] Firebase initialization: $e');
  }

  try {
    await SupabaseConfig.initialize();
    await AuthController.instance.init();
    debugPrint('[NYIKA] Supabase and authentication initialized');
  } catch (e) {
    debugPrint('[NYIKA] Backend initialization: $e');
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

  bool _pushStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_pushStarted) return;
    _pushStarted = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializePush();
    });
  }

  Future<void> _initializePush() async {
    try {
      await PushNotificationService.instance.initialize();
      debugPrint('[NYIKA] Push notifications initialized');
    } catch (e) {
      debugPrint('[NYIKA] Push initialization failed: $e');
    }

    try {
      await AppBadgeSyncService.refreshNow();
      debugPrint('[NYIKA] Badge refreshed');
    } catch (e) {
      debugPrint('[NYIKA] Badge refresh: $e');
    }
  }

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
