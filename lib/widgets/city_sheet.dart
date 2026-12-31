import 'package:flutter/material.dart';

import '../models/city.dart';
import '../providers/settings_provider.dart';

/// List of cities with a search box. The first row goes back to GPS.
Future<void> showCitySheet(
  BuildContext context,
  SettingsProvider settings,
) async {
  final choice = await showModalBottomSheet<({City? city})>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CityList(selected: settings.settings.city),
  );
  if (choice != null) await settings.setCity(choice.city);
}

class _CityList extends StatefulWidget {
  const _CityList({required this.selected});

  final City? selected;

  @override
  State<_CityList> createState() => _CityListState();
}

class _CityListState extends State<_CityList> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final cities = pakistanCities
        .where((c) => c.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();
    return Padding(
      // Keeps the list above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (text) => setState(() => _search = text.trim()),
              decoration: const InputDecoration(
                labelText: 'Search city',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                if (_search.isEmpty)
                  ListTile(
                    leading: const Icon(Icons.my_location),
                    title: const Text('Use my current location'),
                    trailing: widget.selected == null
                        ? const Icon(Icons.done)
                        : null,
                    onTap: () => Navigator.pop(context, (city: null)),
                  ),
                for (final city in cities)
                  ListTile(
                    leading: const Icon(Icons.location_city),
                    title: Text(city.name),
                    trailing: city == widget.selected
                        ? const Icon(Icons.done)
                        : null,
                    onTap: () => Navigator.pop(context, (city: city)),
                  ),
                if (cities.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No city found. Try the nearest big city.',
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
