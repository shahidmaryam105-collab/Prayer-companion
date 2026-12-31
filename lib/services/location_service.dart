import 'dart:async';

import 'package:geolocator/geolocator.dart';

enum LocationProblem {
  serviceOff('Location is turned off on this phone.'),
  denied('The app is not allowed to use your location.'),
  deniedForever(
    'Location is blocked for this app. You can allow it in the phone settings.',
  ),
  notFound('Your location could not be found.');

  const LocationProblem(this.message);
  final String message;
}

class LocationException implements Exception {
  const LocationException(this.problem);
  final LocationProblem problem;
}

typedef Coordinates = ({double latitude, double longitude});

/// Reads the GPS position and handles all permission cases.
class LocationService {
  /// [askPermission] is false when we only check again in the background, so
  /// the permission window does not open again and again.
  Future<Coordinates> currentPosition({bool askPermission = true}) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationProblem.serviceOff);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && askPermission) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationProblem.deniedForever);
    }
    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {
      throw const LocationException(LocationProblem.denied);
    }

    try {
      // Low accuracy is enough for prayer times. It is faster and saves battery.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return (latitude: position.latitude, longitude: position.longitude);
    } catch (_) {
      // Indoors the GPS can fail, so try the last position the phone knows.
      final last = await Geolocator.getLastKnownPosition();
      if (last == null) {
        throw const LocationException(LocationProblem.notFound);
      }
      return (latitude: last.latitude, longitude: last.longitude);
    }
  }

  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  Future<void> openAppSettings() => Geolocator.openAppSettings();
}
