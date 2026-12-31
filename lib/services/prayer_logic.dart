import '../models/prayer.dart';
import '../models/prayer_timings.dart';

/// The rules of the app as plain functions. They use no screen, database or
/// internet, so they are easy to test.

/// All saved statuses: date text -> prayer -> status.
typedef PrayerLog = Map<String, Map<Prayer, PrayerStatus>>;

/// One prayer on one day.
typedef PrayerSlot = ({DateTime date, Prayer prayer});

typedef UpcomingPrayer = ({Prayer prayer, DateTime time});

/// Fajr of the day after [today]. If tomorrow is not loaded we use today's
/// Fajr time, which is only about a minute different.
DateTime nextDayFajr(PrayerTimings today, PrayerTimings? tomorrow) =>
    tomorrow?.fajr ?? today.forDate(addDays(today.date, 1)).fajr;

/// The next prayer to begin. After Isha it is tomorrow's Fajr.
UpcomingPrayer nextPrayer(
  DateTime now,
  PrayerTimings today,
  PrayerTimings? tomorrow,
) {
  for (final prayer in Prayer.values) {
    final time = today.startOf(prayer);
    if (time.isAfter(now)) return (prayer: prayer, time: time);
  }
  return (prayer: Prayer.fajr, time: nextDayFajr(today, tomorrow));
}

/// When the time of [prayer] ends. After this moment it counts as missed.
DateTime endOf(Prayer prayer, PrayerTimings today, PrayerTimings? tomorrow) =>
    switch (prayer) {
      Prayer.fajr => today.sunrise,
      Prayer.dhuhr => today.asr,
      Prayer.asr => today.maghrib,
      Prayer.maghrib => today.isha,
      Prayer.isha => nextDayFajr(today, tomorrow),
    };

bool hasStarted(Prayer prayer, DateTime now, PrayerTimings today) =>
    !today.startOf(prayer).isAfter(now);

bool hasEnded(
  Prayer prayer,
  DateTime now,
  PrayerTimings today,
  PrayerTimings? tomorrow,
) => !endOf(prayer, today, tomorrow).isAfter(now);

/// Between midnight and Fajr, yesterday's Isha can still be offered.
bool isYesterdayIshaOpen(DateTime now, PrayerTimings today) =>
    now.isBefore(today.fajr);

/// Where tracking begins for a new user: the first prayer that has not ended.
/// Earlier prayers are not counted as missed.
PrayerSlot firstTrackedPrayer(
  DateTime now,
  PrayerTimings today,
  PrayerTimings? tomorrow,
) {
  final prayer = Prayer.values.firstWhere(
    (p) => !hasEnded(p, now, today, tomorrow),
    orElse: () => Prayer.isha,
  );
  return (date: today.date, prayer: prayer);
}

/// Finds prayers that ended without any saved status.
///
/// [includeToday] is false when we only have old saved times, because they
/// are not exact enough to say that a prayer of today has ended.
List<PrayerSlot> findMissed({
  required DateTime now,
  required PrayerSlot start,
  required PrayerTimings today,
  required PrayerTimings? tomorrow,
  required PrayerLog log,
  bool includeToday = true,
}) {
  final missed = <PrayerSlot>[];
  final yesterday = addDays(today.date, -1);

  for (
    var day = dayOnly(start.date);
    !day.isAfter(today.date);
    day = addDays(day, 1)
  ) {
    for (final prayer in Prayer.values) {
      final beforeStart =
          day == dayOnly(start.date) && prayer.index < start.prayer.index;
      final alreadySaved = log[dateKey(day)]?[prayer] != null;
      if (beforeStart || alreadySaved) continue;

      final bool ended;
      if (day == today.date) {
        ended = includeToday && hasEnded(prayer, now, today, tomorrow);
      } else if (day == yesterday && prayer == Prayer.isha) {
        ended = !isYesterdayIshaOpen(now, today);
      } else {
        ended = true;
      }
      if (ended) missed.add((date: day, prayer: prayer));
    }
  }
  return missed;
}

/// Number of full days in a row with all five prayers offered on time.
///
/// An unfinished day does not break the streak. That is today, and also
/// yesterday while its Isha is still open.
int currentStreak(
  PrayerLog log,
  DateTime today, {
  bool yesterdayIshaOpen = false,
}) {
  bool isFull(DateTime day) =>
      Prayer.values.every((p) => log[dateKey(day)]?[p] == PrayerStatus.offered);

  var day = dayOnly(today);
  if (!isFull(day)) day = addDays(day, -1);
  if (yesterdayIshaOpen && !isFull(day)) day = addDays(day, -1);

  var streak = 0;
  while (isFull(day)) {
    streak++;
    day = addDays(day, -1);
  }
  return streak;
}

/// How many prayers are still to be made up, for each prayer.
Map<Prayer, int> qazaCounts(PrayerLog log) => {
  for (final prayer in Prayer.values)
    prayer: log.values
        .where((day) => day[prayer] == PrayerStatus.missed)
        .length,
};

/// Text for a countdown, for example 02:05:09.
String formatCountdown(Duration left) {
  final safe = left.isNegative ? Duration.zero : left;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(safe.inHours)}:${two(safe.inMinutes % 60)}:'
      '${two(safe.inSeconds % 60)}';
}
