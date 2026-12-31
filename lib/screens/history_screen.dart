import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/prayer.dart';
import '../models/prayer_timings.dart';
import '../providers/log_provider.dart';
import '../providers/timings_provider.dart';
import '../services/prayer_logic.dart';
import '../widgets/message_view.dart';
import '../widgets/status_sheet.dart';
import '../widgets/status_style.dart';

/// Last 7 days and the streak. Tap an icon to correct a prayer.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final log = context.watch<LogProvider>();
    final times = context.watch<TimingsProvider>();
    final now = DateTime.now();
    final today = dayOnly(now);
    // Right after midnight the old day can still be loaded.
    final todayTimes = times.today?.date == today ? times.today : null;

    final Widget body;
    if (log.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (log.hasError) {
      body = MessageView(
        icon: Icons.error_outline,
        title: 'Record not available',
        text: 'Your prayer record could not be opened.',
        actions: [
          FilledButton(onPressed: log.load, child: const Text('Try again')),
        ],
      );
    } else {
      final streak = currentStreak(
        log.log,
        today,
        yesterdayIshaOpen:
            todayTimes != null && isYesterdayIshaOpen(now, todayTimes),
      );
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StreakCard(streak: streak),
          const SizedBox(height: 16),
          if (log.log.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'No record yet. Tick a prayer on Home and it will show here.',
              ),
            ),
          for (var i = 0; i < 7; i++) ...[
            _DayCard(
              date: addDays(today, -i),
              now: now,
              today: today,
              todayTimes: todayTimes,
              tomorrowTimes: times.tomorrow,
              log: log,
            ),
            const SizedBox(height: 8),
          ],
          const _Legend(),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Last 7 days')),
      body: body,
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Text(
              '$streak',
              style: text.displaySmall?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                streak == 0
                    ? 'Offer all five prayers in a day to start a streak.'
                    : '${streak == 1 ? 'day' : 'days'} in a row with all '
                          'five prayers offered on time.',
                style: text.bodyLarge?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.date,
    required this.now,
    required this.today,
    required this.todayTimes,
    required this.tomorrowTimes,
    required this.log,
  });

  final DateTime date;
  final DateTime now;
  final DateTime today;
  final PrayerTimings? todayTimes;
  final PrayerTimings? tomorrowTimes;
  final LogProvider log;

  String get _title {
    if (date == today) return 'Today';
    if (date == addDays(today, -1)) return 'Yesterday';
    return DateFormat('EEEE d MMMM').format(date);
  }

  /// Has the time of this prayer begun, and is it over?
  ({bool started, bool ended}) _state(Prayer prayer) {
    final times = todayTimes;
    if (date == today) {
      // Without prayer times we do not know, so today cannot be changed.
      if (times == null) return (started: false, ended: false);
      return (
        started: hasStarted(prayer, now, times),
        ended: hasEnded(prayer, now, times, tomorrowTimes),
      );
    }
    final ishaOpen =
        prayer == Prayer.isha &&
        date == addDays(today, -1) &&
        times != null &&
        isYesterdayIshaOpen(now, times);
    return (started: true, ended: !ishaOpen);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 4),
              child: Text(
                _title,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            Row(
              children: [
                for (final prayer in Prayer.values)
                  Expanded(child: _cell(context, prayer)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, Prayer prayer) {
    final status = log.statusOf(date, prayer);
    final style = statusStyle(context, status);
    final state = _state(prayer);
    return Semantics(
      button: state.started,
      label: '${prayer.label}: ${status?.label ?? 'no record'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: !state.started
            ? null
            : () => showStatusSheet(
                context,
                log: log,
                date: date,
                prayer: prayer,
                ended: state.ended,
              ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Icon(
                style.icon,
                color: state.started
                    ? style.color
                    : Theme.of(context).disabledColor,
              ),
              const SizedBox(height: 4),
              FittedBox(
                child: Text(
                  prayer.label,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final status in PrayerStatus.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                statusStyle(context, status).icon,
                size: 18,
                color: statusStyle(context, status).color,
              ),
              const SizedBox(width: 4),
              Text(status.label),
            ],
          ),
      ],
    );
  }
}
