import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/log_provider.dart';
import '../providers/timings_provider.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Shows Login or the app. It changes by itself after login and logout.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<User?> _users = context.read<AuthService>().userChanges;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _users,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();

        // The key makes new providers for each user, so records never mix.
        return MultiProvider(
          key: ValueKey(user.uid),
          providers: [
            ChangeNotifierProvider(
              create: (context) => TimingsProvider(
                settings: context.read(),
                settingsService: context.read(),
                location: context.read(),
                repository: context.read(),
              ),
            ),
            ChangeNotifierProvider(
              create: (context) => LogProvider(
                userId: user.uid,
                database: context.read(),
                settingsService: context.read(),
              ),
            ),
          ],
          child: MainShell(email: user.email ?? ''),
        );
      },
    );
  }
}
