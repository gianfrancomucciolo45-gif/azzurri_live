import 'dart:io';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:path_provider/path_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Istanza globale per flutter_local_notifications
// ─────────────────────────────────────────────────────────────────────────────
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// ─────────────────────────────────────────────────────────────────────────────
// Entry point
// ─────────────────────────────────────────────────────────────────────────────
Future<void> main() async {
  // Preserva la splash screen nativa fino alla fine dell'inizializzazione.
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // ── Edge-to-edge (Android 14+) ────────────────────────────────────────────
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  // ── Hive ──────────────────────────────────────────────────────────────────
  final Directory appDocDir = await getApplicationDocumentsDirectory();
  await Hive.initFlutter(appDocDir.path);

  await Future.wait([
    Hive.openBox<dynamic>('news_cache'),
    Hive.openBox<dynamic>('preferences'),
    Hive.openBox<dynamic>('reading_history'),
    Hive.openBox<dynamic>('favorites'),
  ]);

  // ── Firebase ──────────────────────────────────────────────────────────────
  await Firebase.initializeApp();

  // ── Flutter Local Notifications ───────────────────────────────────────────
  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );
  await flutterLocalNotificationsPlugin.initialize(
    const InitializationSettings(android: androidSettings, iOS: iosSettings),
  );

  // ── Awesome Notifications ─────────────────────────────────────────────────
  await AwesomeNotifications().initialize(
    null,
    [
      NotificationChannel(
        channelGroupKey: 'azzurri_live_group',
        channelKey: 'news_channel',
        channelName: 'Notizie',
        channelDescription: 'Notifiche per le ultime notizie',
        defaultColor: const Color(0xFF003366),
        ledColor: Colors.white,
        importance: NotificationImportance.High,
        playSound: true,
      ),
      NotificationChannel(
        channelGroupKey: 'azzurri_live_group',
        channelKey: 'match_channel',
        channelName: 'Partite',
        channelDescription: 'Aggiornamenti in tempo reale sulle partite',
        defaultColor: const Color(0xFF003366),
        ledColor: Colors.white,
        importance: NotificationImportance.Max,
        playSound: true,
      ),
    ],
    channelGroups: [
      NotificationChannelGroup(
        channelGroupKey: 'azzurri_live_group',
        channelGroupName: 'Azzurri Live',
      ),
    ],
    debug: false,
  );

  // ── OneSignal ─────────────────────────────────────────────────────────────
  // L'App ID viene iniettato tramite --dart-define=ONESIGNAL_APP_ID=<id>
  // durante la build (CI/CD) oppure in un file .env locale non committato.
  const String onesignalAppId = String.fromEnvironment(
    'ONESIGNAL_APP_ID',
    defaultValue: 'YOUR_ONESIGNAL_APP_ID_HERE',
  );
  OneSignal.Debug.setLogLevel(OSLogLevel.none);
  OneSignal.initialize(onesignalAppId);
  await OneSignal.Notifications.requestPermission(true);

  FlutterNativeSplash.remove();

  runApp(const ProviderScope(child: AzzurriLiveApp()));
}

// ─────────────────────────────────────────────────────────────────────────────
// App root
// ─────────────────────────────────────────────────────────────────────────────
class AzzurriLiveApp extends ConsumerWidget {
  const AzzurriLiveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FirebaseAnalytics analytics = FirebaseAnalytics.instance;

    return MaterialApp(
      title: 'Azzurri Live',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [FirebaseAnalyticsObserver(analytics: analytics)],
      // ── Material 3 con ColorScheme.fromSeed (Material You) ────────────────
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF003366), // blu Nazionale Italiana
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF003366),
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: const _PlaceholderHome(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Schermata placeholder – sostituire con il router/navigazione reale
// ─────────────────────────────────────────────────────────────────────────────
class _PlaceholderHome extends StatelessWidget {
  const _PlaceholderHome();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Azzurri Live')),
      body: const Center(child: Text('Benvenuto in Azzurri Live!')),
    );
  }
}
