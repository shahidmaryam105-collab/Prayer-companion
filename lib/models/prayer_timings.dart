import 'prayer.dart';

/// Prayer times of one day. Sunrise is included because Fajr ends at sunrise.
class PrayerTimings {
  const PrayerTimings({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final DateTime date;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  /// Reads the Aladhan response. The times are inside data > timings.
  factory PrayerTimings.fromJson(Map<String, dynamic> json, DateTime date) {
    final data = json['data'];
    final timings = data is Map<String, dynamic> ? data['timings'] : null;
    if (timings is! Map<String, dynamic>) {
      throw const FormatException('The response has no timings');
    }
    return PrayerTimings._fromTexts(
      date,
      (name) => timings[name[0].toUpperCase() + name.substring(1)],
    );
  }

  /// Reads one row of the cached_timings table.
  factory PrayerTimings.fromMap(Map<String, Object?> row) =>
      PrayerTimings._fromTexts(
        DateTime.parse(row['date'] as String),
        (name) => row[name],
      );

  factory PrayerTimings._fromTexts(
    DateTime date,
    Object? Function(String name) read,
  ) {
    final day = dayOnly(date);
    DateTime time(String name) => _parseTime(name, read(name), day);

    final maghrib = time('maghrib');
    var isha = time('isha');
    // In some places Isha is after midnight, so it belongs to the next date.
    if (isha.isBefore(maghrib)) {
      isha = DateTime(day.year, day.month, day.day + 1, isha.hour, isha.minute);
    }
    return PrayerTimings(
      date: day,
      fajr: time('fajr'),
      sunrise: time('sunrise'),
      dhuhr: time('dhuhr'),
      asr: time('asr'),
      maghrib: maghrib,
      isha: isha,
    );
  }

  /// Turns "05:54" or "05:54 (PKT)" into a DateTime on [day].
  static DateTime _parseTime(String name, Object? value, DateTime day) {
    final match = value is String
        ? RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value)
        : null;
    if (match == null) {
      throw FormatException('Time for $name is missing or wrong: $value');
    }
    return DateTime(
      day.year,
      day.month,
      day.day,
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
    );
  }

  /// Only the time columns. The cache adds the place and the method.
  Map<String, Object?> toMap() => {
    'date': dateKey(date),
    'fajr': _text(fajr),
    'sunrise': _text(sunrise),
    'dhuhr': _text(dhuhr),
    'asr': _text(asr),
    'maghrib': _text(maghrib),
    'isha': _text(isha),
  };

  static String _text(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';

  /// Same clock times on another day. Used when we only have old saved times.
  PrayerTimings forDate(DateTime newDate) =>
      PrayerTimings.fromMap({...toMap(), 'date': dateKey(newDate)});

  /// When the time of [prayer] begins.
  DateTime startOf(Prayer prayer) => switch (prayer) {
    Prayer.fajr => fajr,
    Prayer.dhuhr => dhuhr,
    Prayer.asr => asr,
    Prayer.maghrib => maghrib,
    Prayer.isha => isha,
  };
}
