import 'package:flutter/foundation.dart';

import '../models/prayer.dart';
import '../models/prayer_timings.dart';
import '../services/database_service.dart';
import '../services/prayer_logic.dart';
import '../services/settings_service.dart';

/// The prayer record of one user. Used by Home, History and Qaza.
class LogProvider extends ChangeNotifier {
  LogProvider({
    required this.userId,
    required this._database,
    required this._settingsService,
  });

  final String userId;
  final DatabaseService _database;
  final SettingsService _settingsService;

  PrayerLog _log = {};
  bool isLoading = true;
  bool hasError = false;
  bool _disposed = false;

  PrayerLog get log => _log;

  PrayerStatus? statusOf(DateTime date, Prayer prayer) =>
      _log[dateKey(date)]?[prayer];

  Map<Prayer, int> get counts => qazaCounts(_log);

  Future<void> load() async {
    try {
      _log = await _database.readLog(userId);
      hasError = false;
    } catch (e) {
      debugPrint('Reading the prayer log failed: $e');
      hasError = true;
    }
    isLoading = false;
    if (!_disposed) notifyListeners();
  }

  /// Saves a status. Null removes it.
  Future<void> setStatus(
    DateTime date,
    Prayer prayer,
    PrayerStatus? status,
  ) async {
    if (status == null) {
      await _database.deleteStatus(userId, date, prayer);
    } else {
      await _database.saveStatus(userId, date, prayer, status);
    }
    await load();
  }

  /// Marks the oldest missed prayer of this kind as made up.
  /// Gives back its date, so the user can undo it.
  Future<DateTime?> markOneMadeUp(Prayer prayer) async {
    final dates =
        _log.entries
            .where((day) => day.value[prayer] == PrayerStatus.missed)
            .map((day) => day.key)
            .toList()
          ..sort();
    if (dates.isEmpty) return null;
    final date = DateTime.parse(dates.first);
    await setStatus(date, prayer, PrayerStatus.qazaDone);
    return date;
  }

  /// Saves every prayer that ended without a tick as missed.
  Future<void> syncMissed(
    PrayerTimings today,
    PrayerTimings? tomorrow, {
    required bool timesAreExact,
  }) async {
    final now = DateTime.now();
    // Just after midnight the old day can still be loaded. Wait for the new one.
    if (today.date != dayOnly(now)) return;

    try {
      var start = await _settingsService.trackingStart(userId);
      if (start == null) {
        start = firstTrackedPrayer(now, today, tomorrow);
        await _settingsService.saveTrackingStart(userId, start);
      }
      final missed = findMissed(
        now: now,
        start: start,
        today: today,
        tomorrow: tomorrow,
        log: await _database.readLog(userId),
        includeToday: timesAreExact,
      );
      if (missed.isNotEmpty) await _database.addMissed(userId, missed);
    } catch (e) {
      debugPrint('Saving missed prayers failed: $e');
    }
    await load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
