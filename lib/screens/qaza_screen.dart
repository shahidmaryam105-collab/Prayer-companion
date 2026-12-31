import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/prayer.dart';
import '../providers/log_provider.dart';
import '../widgets/message_view.dart';

/// Missed prayers that still have to be made up.
class QazaScreen extends StatelessWidget {
  const QazaScreen({super.key});

  Future<void> _madeUp(
    BuildContext context,
    LogProvider log,
    Prayer prayer,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final date = await log.markOneMadeUp(prayer);
    if (date == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${prayer.label} of ${DateFormat('d MMMM').format(date)} made up',
          ),
          // Some Flutter versions keep a snack bar with a button open.
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => log.setStatus(date, prayer, PrayerStatus.missed),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final log = context.watch<LogProvider>();
    final text = Theme.of(context).textTheme;
    final counts = log.counts;
    final total = counts.values.fold(0, (sum, n) => sum + n);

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
    } else if (total == 0) {
      body = const MessageView(
        icon: Icons.check_circle_outline,
        title: 'Nothing to make up',
        text: 'A prayer you do not tick in time will be counted here.',
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('$total', style: text.displayMedium),
          Text(
            total == 1 ? 'prayer to make up' : 'prayers to make up',
            style: text.titleMedium,
          ),
          const SizedBox(height: 16),
          for (final prayer in Prayer.values)
            if (counts[prayer]! > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(prayer.label, style: text.titleMedium),
                              Text('${counts[prayer]} missed'),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () => _madeUp(context, log, prayer),
                          child: const Text('Made up one'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 8),
          Text(
            'The oldest missed prayer is marked first.',
            style: text.bodySmall,
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Qaza prayers')),
      body: body,
    );
  }
}
