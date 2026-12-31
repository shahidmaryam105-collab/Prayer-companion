import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/prayer.dart';
import '../models/prayer_timings.dart';
import '../providers/log_provider.dart';
import '../providers/timings_provider.dart';
import '../services/location_service.dart';
import '../services/prayer_logic.dart';
import '../widgets/city_sheet.dart';
import '../widgets/message_view.dart';
import '../widgets/next_prayer_card.dart';
import '../widgets/prayer_tile.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final timings = context.watch<TimingsProvider>();
    final today = timings.today;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Prayer times'),
            Text(
              '${timings.placeLabel}, '
              '${DateFormat('EEE d MMM').format(DateTime.now())}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Choose city',
            icon: const Icon(Icons.location_on_outlined),
            onPressed: () => showCitySheet(context, context.read()),
          ),
        ],
      ),
      body: today != null
          ? _Times(timings: timings, today: today)
          : timings.errorMessage != null && !timings.isLoading
          ? _ErrorState(timings: timings)
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

/// Buttons that fit the location problem.
List<Widget> _locationActions(BuildContext context, TimingsProvider timings) {
  final problem = timings.locationProblem;
  return [
    if (problem != null)
      FilledButton(
        onPressed: () => showCitySheet(context, context.read()),
        child: const Text('Choose city'),
      ),
    if (problem == LocationProblem.serviceOff)
      OutlinedButton(
        onPressed: timings.openLocationSettings,
        child: const Text('Turn on location'),
      )
    else if (problem == LocationProblem.deniedForever)
      OutlinedButton(
        onPressed: timings.openAppSettings,
        child: const Text('Open app settings'),
      )
    else
      OutlinedButton(onPressed: timings.load, child: const Text('Try again')),
  ];
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.timings});

  final TimingsProvider timings;

  @override
  Widget build(BuildContext context) {
    final isLocation = timings.locationProblem != null;
    return MessageView(
      icon: isLocation ? Icons.location_off : Icons.cloud_off,
      title: isLocation ? 'Location needed' : 'No prayer times',
      text: isLocation
          ? '${timings.errorMessage} You can also choose your city.'
          : timings.errorMessage!,
      actions: _locationActions(context, timings),
    );
  }
}

class _Times extends StatelessWidget {
  const _Times({required this.timings, required this.today});

  final TimingsProvider timings;
  final PrayerTimings today;

  @override
  Widget build(BuildContext context) {
    final log = context.watch<LogProvider>();
    final now = DateTime.now();
    final tomorrow = timings.tomorrow;

    final offered = Prayer.values
        .where((p) => log.statusOf(today.date, p) == PrayerStatus.offered)
        .length;

    final header = <Widget>[
      if (timings.savedOn != null)
        _Notice(
          icon: Icons.cloud_off,
          text:
              'Old times, saved on '
              '${DateFormat('d MMMM').format(timings.savedOn!)}. '
              'Connect to the internet to update.',
        ),
      if (timings.locationProblem != null)
        _Notice(
          icon: Icons.location_off,
          text:
              '${timings.locationProblem!.message} '
              'Showing times for your last place.',
          actions: _locationActions(context, timings),
        ),
      if (log.hasError)
        _Notice(
          icon: Icons.error_outline,
          text: 'Your prayer record could not be opened.',
          actions: [
            OutlinedButton(onPressed: log.load, child: const Text('Try again')),
          ],
        ),
      NextPrayerCard(today: today, tomorrow: tomorrow, offeredToday: offered),
    ];

    final yesterday = addDays(today.date, -1);
    final prayers = <Widget>[
      if (isYesterdayIshaOpen(now, today))
        PrayerTile(
          title: "Yesterday's Isha",
          prayer: Prayer.isha,
          date: yesterday,
          log: log,
          started: true,
          ended: false,
        ),
      for (final prayer in Prayer.values)
        PrayerTile(
          prayer: prayer,
          date: today.date,
          time: today.startOf(prayer),
          log: log,
          started: hasStarted(prayer, now, today),
          ended: hasEnded(prayer, now, today, tomorrow),
        ),
    ];

    return RefreshIndicator(
      onRefresh: timings.load,
      child: LayoutBuilder(
        builder: (context, box) {
          // Landscape and tablets: two columns side by side.
          if (box.maxWidth >= 560) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _Column(children: header)),
                Expanded(child: _Column(children: prayers)),
              ],
            );
          }
          return _Column(children: [...header, ...prayers]);
        },
      ),
    );
  }
}

class _Column extends StatelessWidget {
  const _Column({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView.separated(
    // Always scrollable, so pull to refresh also works on a tall screen.
    physics: const AlwaysScrollableScrollPhysics(),
    primary: false,
    padding: const EdgeInsets.all(16),
    itemCount: children.length,
    separatorBuilder: (_, _) => const SizedBox(height: 8),
    itemBuilder: (_, i) => children[i],
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    this.actions = const [],
  });

  final IconData icon;
  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colors.onSecondaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(color: colors.onSecondaryContainer),
                  ),
                ),
              ],
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: actions),
            ],
          ],
        ),
      ),
    );
  }
}
