import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/city.dart';
import '../services/settings_service.dart';

/// Holds the settings and tells the screens when they change.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._service, this._settings);

  final SettingsService _service;
  AppSettings _settings;

  AppSettings get settings => _settings;

  Future<void> setMethod(int method) => _update(
    AppSettings(method: method, school: _settings.school, city: _settings.city),
  );

  Future<void> setSchool(int school) => _update(
    AppSettings(method: _settings.method, school: school, city: _settings.city),
  );

  /// Null means: use GPS.
  Future<void> setCity(City? city) => _update(
    AppSettings(method: _settings.method, school: _settings.school, city: city),
  );

  Future<void> _update(AppSettings settings) async {
    _settings = settings;
    notifyListeners();
    await _service.save(settings);
  }
}
