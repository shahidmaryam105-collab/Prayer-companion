import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/prayer.dart';
import '../models/prayer_timings.dart';
import '../services/prayer_logic.dart';

/// Shows the next prayer and a countdown. The colors follow the sky before
/// that prayer, so the user feels the time of day.
class NextPrayerCard extends StatefulWidget {
  const NextPrayerCard({
    super.key,
    required this.today,
    required this.tomorrow,
    required this.offeredToday,
  });

  final PrayerTimings today;
  final PrayerTimings? tomorrow;
  final int offeredToday;

  @override
  State<NextPrayerCard> createState() => _NextPrayerCardState();
}

class _NextPrayerCardState extends State<NextPrayerCard> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    // Only this card is drawn again every second, not the whole page.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  static List<Color> _sky(Prayer next) => switch (next) {
    Prayer.fajr => const [Color(0xFF101B3B), Color(0xFF2C3E73)],
    Prayer.dhuhr => const [Color(0xFF14507A), Color(0xFF1F6F8B)],
    Prayer.asr => const [Color(0xFF14665A), Color(0xFF2B7560)],
    Prayer.maghrib => const [Color(0xFF7A3B1D), Color(0xFFA14F24)],
    Prayer.isha => const [Color(0xFF3B2459), Color(0xFF7A3550)],
  };

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = nextPrayer(now, widget.today, widget.tomorrow);
    final text = Theme.of(context).textTheme
        .apply(bodyColor: Colors.white, displayColor: Colors.white);
    final isTomorrow = dayOnly(next.time) != dayOnly(now);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _sky(next.prayer),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Next prayer', style: text.titleSmall),
          const SizedBox(height: 4),
          Text(
            '${next.prayer.label} at ${DateFormat.jm().format(next.time)}'
            '${isTomorrow ? ' tomorrow' : ''}',
            style: text.titleLarge,
          ),
          const SizedBox(height: 12),
          FittedBox(
            child: Text(
              formatCountdown(next.time.difference(now)),
              style: text.displayMedium?.copyWith(
                fontWeight: FontWeight.w600,
                // Equal width digits, so the text does not shake.
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${widget.offeredToday} of 5 offered today',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: widget.offeredToday / 5,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            color: Colors.white,
            backgroundColor: Colors.white24,
          ),
        ],
      ),
    );
  }
}
