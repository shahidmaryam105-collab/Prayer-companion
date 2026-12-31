import '../models/prayer.dart';
import '../models/prayer_timings.dart';
import 'aladhan_service.dart';
import 'database_service.dart';
import 'location_service.dart';

/// [savedOn] is set only when we had to use old times from another day.
typedef TimingsResult = ({PrayerTimings timings, DateTime? savedOn});

/// Decides where the prayer times come from: the phone or the internet.
class TimingsRepository {
  TimingsRepository(this._api, this._database);

  final AladhanService _api;
  final DatabaseService _database;

  /// About 30 km. Prayer times change only 1 or 2 minutes in this distance.
  static const _nearby = 0.3;

  /// 1. Use saved times of this day and place.
  /// 2. Else download them and save them.
  /// 3. Without internet use saved times from nearby.
  /// 4. If [allowOld] is true, use the newest saved times of another day.
  Future<TimingsResult> getTimings({
    required DateTime date,
    required Coordinates place,
    required int method,
    required int school,
    bool allowOld = false,
  }) async {
    // Two decimals are about 1 km, so small movements use the same saved row.
    final latitude = _round(place.latitude);
    final longitude = _round(place.longitude);

    Future<PrayerTimings?> saved(double margin, {DateTime? day}) =>
        _database.findTimings(
          latitude: latitude,
          longitude: longitude,
          method: method,
          school: school,
          margin: margin,
          date: day,
        );

    final exact = await saved(0.001, day: date);
    if (exact != null) return (timings: exact, savedOn: null);

    try {
      final fresh = await _api.fetchTimings(
        date: date,
        latitude: latitude,
        longitude: longitude,
        method: method,
        school: school,
      );
      await _database.saveTimings(
        fresh,
        latitude: latitude,
        longitude: longitude,
        method: method,
        school: school,
      );
      return (timings: fresh, savedOn: null);
    } on ApiException {
      final near = await saved(_nearby, day: date);
      if (near != null) return (timings: near, savedOn: null);

      final old = allowOld ? await saved(_nearby) : null;
      if (old == null) rethrow;
      return (timings: old.forDate(dayOnly(date)), savedOn: old.date);
    }
  }

  static double _round(double value) => (value * 100).roundToDouble() / 100;
}
