/// The five daily prayers, in the order they are offered.
enum Prayer {
  fajr('Fajr'),
  dhuhr('Dhuhr'),
  asr('Asr'),
  maghrib('Maghrib'),
  isha('Isha');

  const Prayer(this.label);

  /// Name shown on the screen.
  final String label;
}

/// What happened to a prayer. [dbValue] is the text saved in the database.
enum PrayerStatus {
  offered('offered', 'Offered'),
  missed('missed', 'Missed'),
  qazaDone('qaza_done', 'Made up');

  const PrayerStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static PrayerStatus fromDb(String value) =>
      values.firstWhere((status) => status.dbValue == value);
}

/// Removes the time part, so two moments on the same day become equal.
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Moves a date by whole days. This is safer than adding 24 hours, because
/// some countries have days of 23 or 25 hours.
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

/// Text form of a date, for example 2026-12-29. Used as a key in the database.
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
