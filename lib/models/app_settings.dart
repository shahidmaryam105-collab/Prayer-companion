import 'city.dart';

/// Choices the user makes on the Settings screen.
class AppSettings {
  const AppSettings({this.method = 1, this.school = 1, this.city});

  /// Aladhan calculation method. 1 = University of Islamic Sciences, Karachi.
  final int method;

  /// Asr method. 1 = Hanafi, 0 = Shafi.
  final int school;

  /// City picked by hand. When it is null, the app uses GPS.
  final City? city;

  static const Map<int, String> methods = {
    1: 'University of Islamic Sciences, Karachi',
    3: 'Muslim World League',
    2: 'Islamic Society of North America',
    4: 'Umm Al-Qura University, Makkah',
    5: 'Egyptian General Authority of Survey',
    15: 'Moonsighting Committee Worldwide',
  };

  static const Map<int, String> schools = {
    1: 'Hanafi (later Asr)',
    0: 'Shafi, Maliki, Hanbali (earlier Asr)',
  };
}
