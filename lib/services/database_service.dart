import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/prayer.dart';
import '../models/prayer_timings.dart';
import 'prayer_logic.dart';

/// The SQLite database on the phone. All SQL of the app is in this file.
class DatabaseService {
  Future<Database>? _opening;

  /// Opens the database only once, on first use.
  Future<Database> get _db => _opening ??= _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'prayer_companion.db');
    return openDatabase(path, version: 1, onCreate: _createTables);
  }

  Future<void> _createTables(Database db, int version) async {
    // UNIQUE: one user has only one status for a prayer on a day.
    await db.execute('''
      CREATE TABLE prayer_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL,
        date TEXT NOT NULL,
        prayer TEXT NOT NULL,
        status TEXT NOT NULL,
        UNIQUE (userId, date, prayer)
      )
    ''');
    await db.execute('''
      CREATE TABLE cached_timings (
        date TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        method INTEGER NOT NULL,
        school INTEGER NOT NULL,
        fajr TEXT NOT NULL,
        sunrise TEXT NOT NULL,
        dhuhr TEXT NOT NULL,
        asr TEXT NOT NULL,
        maghrib TEXT NOT NULL,
        isha TEXT NOT NULL,
        PRIMARY KEY (date, latitude, longitude, method, school)
      )
    ''');
  }

  // ---------- prayer_log ----------

  Future<PrayerLog> readLog(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'prayer_log',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    final PrayerLog log = {};
    for (final row in rows) {
      final day = log.putIfAbsent(row['date'] as String, () => {});
      day[Prayer.values.byName(row['prayer'] as String)] = PrayerStatus.fromDb(
        row['status'] as String,
      );
    }
    return log;
  }

  /// Saves a status, or replaces the old one.
  Future<void> saveStatus(
    String userId,
    DateTime date,
    Prayer prayer,
    PrayerStatus status,
  ) async {
    final db = await _db;
    await db.insert(
      'prayer_log',
      _logRow(userId, date, prayer, status),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteStatus(String userId, DateTime date, Prayer prayer) async {
    final db = await _db;
    await db.delete(
      'prayer_log',
      where: 'userId = ? AND date = ? AND prayer = ?',
      whereArgs: [userId, dateKey(date), prayer.name],
    );
  }

  /// Adds missed prayers. "ignore" keeps a status the user already saved.
  Future<void> addMissed(String userId, List<PrayerSlot> slots) async {
    final db = await _db;
    final batch = db.batch();
    for (final slot in slots) {
      batch.insert(
        'prayer_log',
        _logRow(userId, slot.date, slot.prayer, PrayerStatus.missed),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  Map<String, Object?> _logRow(
    String userId,
    DateTime date,
    Prayer prayer,
    PrayerStatus status,
  ) => {
    'userId': userId,
    'date': dateKey(date),
    'prayer': prayer.name,
    'status': status.dbValue,
  };

  // ---------- cached_timings ----------

  Future<void> saveTimings(
    PrayerTimings timings, {
    required double latitude,
    required double longitude,
    required int method,
    required int school,
  }) async {
    final db = await _db;
    await db.insert('cached_timings', {
      ...timings.toMap(),
      'latitude': latitude,
      'longitude': longitude,
      'method': method,
      'school': school,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Saved times near a place. With a [date] it gives the closest place, and
  /// without one the newest day. [margin] is in degrees (0.3 is about 30 km).
  Future<PrayerTimings?> findTimings({
    required double latitude,
    required double longitude,
    required int method,
    required int school,
    required double margin,
    DateTime? date,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'cached_timings',
      where:
          'method = ? AND school = ? '
          'AND ABS(latitude - ?) <= ? AND ABS(longitude - ?) <= ?'
          '${date == null ? '' : ' AND date = ?'}',
      whereArgs: [
        method,
        school,
        latitude,
        margin,
        longitude,
        margin,
        if (date != null) dateKey(date),
      ],
      // Without a date we want the newest saved day.
      orderBy: date == null
          ? 'date DESC'
          : 'ABS(latitude - $latitude) + ABS(longitude - $longitude)',
      limit: 1,
    );
    return rows.isEmpty ? null : PrayerTimings.fromMap(rows.first);
  }
}
