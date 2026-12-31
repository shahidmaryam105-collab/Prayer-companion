import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_settings.dart';
import '../providers/settings_provider.dart';
import '../services/auth_service.dart';
import '../widgets/city_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.email});

  final String email;

  /// Opens a list and gives back the chosen key.
  Future<int?> _choose(
    BuildContext context,
    String title,
    Map<int, String> options,
    int current,
  ) => showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final option in options.entries)
              ListTile(
                title: Text(option.value),
                trailing: option.key == current ? const Icon(Icons.done) : null,
                onTap: () => Navigator.pop(context, option.key),
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    ),
  );

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthService>();
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Your prayer record stays on this phone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    try {
      await auth.logout();
    } on AuthFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SettingsProvider>();
    final settings = provider.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: const Text('Location'),
            subtitle: Text(settings.city?.name ?? 'Current location (GPS)'),
            onTap: () => showCitySheet(context, provider),
          ),
          ListTile(
            leading: const Icon(Icons.calculate_outlined),
            title: const Text('Calculation method'),
            subtitle: Text(AppSettings.methods[settings.method] ?? ''),
            onTap: () async {
              final method = await _choose(
                context,
                'Calculation method',
                AppSettings.methods,
                settings.method,
              );
              if (method != null && method != settings.method) {
                await provider.setMethod(method);
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.wb_twilight),
            title: const Text('Asr method'),
            subtitle: Text(AppSettings.schools[settings.school] ?? ''),
            onTap: () async {
              final school = await _choose(
                context,
                'Asr method',
                AppSettings.schools,
                settings.school,
              );
              if (school != null && school != settings.school) {
                await provider.setSchool(school);
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Logged in as'),
            subtitle: Text(email),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }
}
