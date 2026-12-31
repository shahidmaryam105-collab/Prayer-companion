import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_theme.dart';
import 'firebase_options.dart';
import 'providers/settings_provider.dart';
import 'screens/auth_gate.dart';
import 'services/aladhan_service.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'services/location_service.dart';
import 'services/settings_service.dart';
import 'services/timings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final settingsService = SettingsService();
  final settings = await settingsService.load();
  final database = DatabaseService();

  runApp(
    // Everything given here can be used by all screens below.
    MultiProvider(
      providers: [
        Provider(create: (_) => AuthService()),
        Provider(create: (_) => LocationService()),
        Provider.value(value: settingsService),
        Provider.value(value: database),
        Provider(create: (_) => TimingsRepository(AladhanService(), database)),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(settingsService, settings),
        ),
      ],
      child: const PrayerCompanionApp(),
    ),
  );
}

class PrayerCompanionApp extends StatelessWidget {
  const PrayerCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Prayer Companion',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const AuthGate(),
    );
  }
}
