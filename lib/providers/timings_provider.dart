import 'package:flutter/foundation.dart';

import '../models/prayer.dart';
import '../models/prayer_timings.dart';
import '../services/aladhan_service.dart';
import '../services/location_service.dart';
import '../services/settings_service.dart';
import '../services/timings_repository.dart';
import 'settings_provider.dart';

/// Loads the prayer times and keeps the state of the Home screen:
/// loading, error or ready.
class TimingsProvider extends ChangeNotifier {
  TimingsProvider({
    required this._settings,
    required this._settingsService,
    required this._location,
    required this._repository,
  }) {
    _settings.addListener(_onSettingsChanged);
  }

  final SettingsProvider _settings;
  final SettingsService _settingsService;
  final LocationService _location;
  final TimingsRepository _repository;

  bool isLoading = false;
  PrayerTimings? today;
  PrayerTimings? tomorrow;

  /// Set when the times are old, saved on another day.
  DateTime? savedOn;

  /// Set when GPS does not work. The screen then offers a manual city.
  LocationProblem? locationProblem;

  /// Set when there are no times to show at all.
  String? errorMessage;

  int _loadNumber = 0;
  bool _disposed = false;

  String get placeLabel => _settings.settings.city?.name ?? 'Current location';

  Future<void> load({bool askPermission = true}) async {
    // If a newer load starts, the result of the older one is ignored.
    final number = ++_loadNumber;
    isLoading = true;
    _notify();

    final settings = _settings.settings;
    LocationProblem? problem;
    String? error;
    TimingsResult? result;
    PrayerTimings? nextDay;

    try {
      final city = settings.city;
      final Coordinates place;
      if (city != null) {
        place = (latitude: city.latitude, longitude: city.longitude);
      } else {
        place = await _gpsPlace(askPermission, (p) => problem = p);
      }

      final now = DateTime.now();
      result = await _repository.getTimings(
        date: dayOnly(now),
        place: place,
        method: settings.method,
        school: settings.school,
        allowOld: true,
      );
      try {
        // Tomorrow is needed after Isha. It also helps when offline tomorrow.
        final next = await _repository.getTimings(
          date: addDays(now, 1),
          place: place,
          method: settings.method,
          school: settings.school,
        );
        nextDay = next.timings;
      } on ApiException {
        nextDay = null;
      }
    } on LocationException catch (e) {
      problem = _realProblem(e.problem, askPermission);
      error = problem!.message;
    } on ApiException catch (e) {
      error = '${e.message} There are no saved times for this place yet.';
    } catch (e) {
      debugPrint('Loading prayer times failed: $e');
      error = 'Something went wrong. Please try again.';
    }

    if (_disposed || number != _loadNumber) return;
    isLoading = false;
    locationProblem = problem;
    errorMessage = error;
    today = result?.timings;
    savedOn = result?.savedOn;
    tomorrow = nextDay;
    _notify();
  }

  /// Android tells us that location is blocked for ever only when we ask for
  /// permission. A quiet check says just "denied", so we keep what we know.
  LocationProblem _realProblem(LocationProblem found, bool askedPermission) {
    final stillBlocked =
        !askedPermission &&
        found == LocationProblem.denied &&
        locationProblem == LocationProblem.deniedForever;
    return stillBlocked ? LocationProblem.deniedForever : found;
  }

  /// GPS position. If GPS fails, the last known place is used.
  Future<Coordinates> _gpsPlace(
    bool askPermission,

    void Function(LocationProblem) onProblem,
  ) async {
    try {
      final position = await _location.currentPosition(
        askPermission: askPermission,
      );
      await _settingsService.saveLastPosition(position);
      return position;
    } on LocationException catch (e) {
      final last = await _settingsService.lastPosition();
      if (last == null) rethrow;
      onProblem(_realProblem(e.problem, askPermission));
      return last;
    }
  }

  /// Loads again only if it is needed: a new day, old times or a problem.
  Future<void> refreshIfNeeded() async {
    if (isLoading) return;
    final loadedDay = today?.date;
    if (loadedDay != dayOnly(DateTime.now()) ||
        savedOn != null ||
        locationProblem != null) {
      await load(askPermission: false);
    }
  }

  Future<void> openLocationSettings() => _location.openLocationSettings();

  Future<void> openAppSettings() => _location.openAppSettings();

  void _onSettingsChanged() {
    // The old times do not match the new settings, so do not show them.
    today = null;
    tomorrow = null;
    savedOn = null;
    load();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }
}
