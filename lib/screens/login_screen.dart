import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../widgets/auth_form.dart';
import 'signup_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return AuthPage(
      title: 'Prayer Companion',
      subtitle: 'Log in to see your prayer times and your record.',
      children: [
        AuthForm(
          buttonText: 'Log in',
          onSubmit: auth.login,
          onForgotPassword: auth.sendPasswordReset,
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const SignupScreen())),
          child: const Text('New here? Create an account'),
        ),
      ],
    );
  }
}
