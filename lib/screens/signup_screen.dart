import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../widgets/auth_form.dart';

class SignupScreen extends StatelessWidget {
  const SignupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return AuthPage(
      showBack: true,
      title: 'Create account',
      subtitle: 'Your prayer record is saved on this phone.',
      children: [
        AuthForm(
          buttonText: 'Sign up',
          confirmPassword: true,
          onSubmit: (email, password) async {
            await auth.signUp(email, password);
            // Firebase logs the new user in, so go back to the first page.
            if (context.mounted) {
              Navigator.of(context).popUntil((route) => route.isFirst);
            }
          },
        ),
      ],
    );
  }
}
