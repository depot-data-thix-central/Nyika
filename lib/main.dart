
// lib/main.dart
// NYIKA SOCIAL — Web and Mobile entry point.
// Démarrage : Hive → Supabase → session → runApp (NetworkProHome ou /login).

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app_router.dart';
import 'nav.dart';
import 'firebase_options.dart';
import 'auth/auth_controller.dart';
import 'supabase/supabase_config.dart';
import 'l10n/app_localizations.dart';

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
    debugPrint('[NYIKA] Background error: $e');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1) Stockage local — nécessaire au snapshot de session.
  try {
    await Hive.initFlutter();
    debugPrint('[NYIKA] Hive initialized');
  } catch (e) {
    debugPrint('[NYIKA] Hive error: $e');
  }

  // 2) Backend + session AVANT le premier écran :
  //    NetworkProHome lit authControllerProvider dès la première frame.
  try {
    await SupabaseConfig.initialize();
    await AuthController.instance.init();
    debugPrint('[NYIKA] Supabase and authentication initialized');
  } catch (e) {
    debugPrint('[NYIKA] Backend initialization: $e');
  }

  // 3) Premier écran : NetworkProHome (ou /login si non authentifié).
  runApp(
    const ProviderScope(
      child: NyikaSocialApp(),
    ),
  );

  // 4) Services non bloquants après le premier frame.
  _initializeBackgroundServices();
}

Future<void> _initializeBackgroundServices() async {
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
    await PushNotificationService.instance.initialize();
    debugPrint('[NYIKA] Push notifications initialized');
  } catch (e) {
    debugPrint('[NYIKA] Push initialization: $e');
  }

  try {
    await AppBadgeSyncService.refreshNow();
    debugPrint('[NYIKA] Badge refreshed');
  } catch (e) {
    debugPrint('[NYIKA] Badge refresh: $e');
  }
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

      // ✅ CORRECTIF ÉCRAN GRIS : sans ces delegates,
      // AppLocalizations.of(context) renvoie null et le "!" plante
      // dans NetworkProHome → ErrorWidget gris en release.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fr'),
        Locale('en'),
        Locale('es'),
        Locale('pt'),
        Locale('sw'),
        Locale('ar'),
        Locale('zh'),
      ],
      locale: const Locale('fr'),

      routerConfig: router,
    );
  }
}
