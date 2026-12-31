import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/prayer.dart';
import '../providers/log_provider.dart';
import 'status_sheet.dart';
import 'status_style.dart';

/// One prayer on the Home screen, with a button to tick it.
class PrayerTile extends StatelessWidget {
  const PrayerTile({
    super.key,
    required this.prayer,
    required this.date,
    required this.log,
    required this.started,
    required this.ended,
    this.time,
    this.title,
  });

  final Prayer prayer;
  final DateTime date;
  final LogProvider log;
  final bool started;
  final bool ended;

  /// Start time. Null for yesterday's Isha.
  final DateTime? time;
  final String? title;

  void _onTap(BuildContext context) {
    final status = log.statusOf(date, prayer);
    if (!ended && status == null) {
      log.setStatus(date, prayer, PrayerStatus.offered);
    } else if (!ended && status == PrayerStatus.offered) {
      log.setStatus(date, prayer, null);
    } else {
      // The time is over, so ask instead of changing the record by accident.
      showStatusSheet(
        context,
        log: log,
        date: date,
        prayer: prayer,
        ended: ended,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final status = log.statusOf(date, prayer);
    final style = statusStyle(context, status);
    final isNow = started && !ended;

    final note = switch (status) {
      final s? => s.label,
      null when isNow => 'Now. Tap when offered',
      null when !started => 'Later',
      null => 'No record',
    };

    return Card(
      color: isNow ? colors.primaryContainer : null,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        enabled: started,
        onTap: started ? () => _onTap(context) : null,
        leading: Icon(style.icon, color: started ? style.color : null),
        title: Text(title ?? prayer.label),
        subtitle: Text(note),
        trailing: time == null
            ? null
            : Text(
                DateFormat.jm().format(time!),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: isNow ? colors.onPrimaryContainer : null),
              ),
      ),
    );
  }
}
