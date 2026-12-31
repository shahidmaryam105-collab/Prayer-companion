import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/prayer.dart';
import '../providers/log_provider.dart';
import 'status_style.dart';

/// Lets the user correct the status of one prayer.
///
/// [ended] is true when the time of the prayer is over. Before that it cannot
/// be missed or made up.
Future<void> showStatusSheet(
  BuildContext context, {
  required LogProvider log,
  required DateTime date,
  required Prayer prayer,
  required bool ended,
}) async {
  final current = log.statusOf(date, prayer);
  final options = <PrayerStatus?>[
    PrayerStatus.offered,
    if (ended) ...[PrayerStatus.missed, PrayerStatus.qazaDone] else null,
  ];

  // A record is needed because "null" is also a choice (not offered yet).
  final choice = await showModalBottomSheet<({PrayerStatus? status})>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${prayer.label}, ${DateFormat('EEEE d MMMM').format(date)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final status in options)
              ListTile(
                leading: Icon(
                  statusStyle(context, status).icon,
                  color: statusStyle(context, status).color,
                ),
                title: Text(switch (status) {
                  PrayerStatus.offered => 'Offered on time',
                  PrayerStatus.missed => 'Missed',
                  PrayerStatus.qazaDone => 'Made up later (Qaza)',
                  null => 'Not offered yet',
                }),
                trailing: status == current ? const Icon(Icons.done) : null,
                onTap: () => Navigator.pop(context, (status: status)),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
  if (choice != null && choice.status != current) {
    await log.setStatus(date, prayer, choice.status);
  }
}
