import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/city.dart';
import '../models/prayer.dart';
import 'location_service.dart';
import 'prayer_logic.dart';

/// Small values saved with SharedPreferences.
class SettingsService {
  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<AppSettings> load() async {
    final prefs = await _prefs;
    return AppSettings(
      method: prefs.getInt('method') ?? 1,
      school: prefs.getInt('school') ?? 1,
      city: City.byName(prefs.getString('city')),
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await _prefs;
    await prefs.setInt('method', settings.method);
    await prefs.setInt('school', settings.school);
    final city = settings.city;
    if (city == null) {
      await prefs.remove('city');
    } else {
      await prefs.setString('city', city.name);
    }
  }

  // The last GPS position is used when GPS does not work.

  Future<Coordinates?> lastPosition() async {
    final prefs = await _prefs;
    final latitude = prefs.getDouble('lastLatitude');
    final longitude = prefs.getDouble('lastLongitude');
    if (latitude == null || longitude == null) return null;
    return (latitude: latitude, longitude: longitude);
  }

  Future<void> saveLastPosition(Coordinates position) async {
    final prefs = await _prefs;
    await prefs.setDouble('lastLatitude', position.latitude);
    await prefs.setDouble('lastLongitude', position.longitude);
  }

  // Each user has an own tracking start, saved like "2026-12-29 asr".

  Future<PrayerSlot?> trackingStart(String userId) async {
    final parts = (await _prefs).getString('trackingStart_$userId')?.split(' ');
    if (parts == null || parts.length != 2) return null;
    return (
      date: DateTime.parse(parts[0]),
      prayer: Prayer.values.byName(parts[1]),
    );
  }

  Future<void> saveTrackingStart(String userId, PrayerSlot start) async {
    await (await _prefs).setString(
      'trackingStart_$userId',
      '${dateKey(start.date)} ${start.prayer.name}',
    );
  }
}
