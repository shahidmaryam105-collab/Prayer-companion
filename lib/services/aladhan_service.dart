import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/prayer_timings.dart';

/// The prayer times could not be downloaded.
class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
}

/// Downloads prayer times from the free Aladhan API.
class AladhanService {
  AladhanService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _timeout = Duration(seconds: 12);

  Future<PrayerTimings> fetchTimings({
    required DateTime date,
    required double latitude,
    required double longitude,
    required int method,
    required int school,
  }) async {
    // The API wants the date as DD-MM-YYYY.
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final uri = Uri.https(
      'api.aladhan.com',
      '/v1/timings/$day-$month-${date.year}',
      {
        'latitude': '$latitude',
        'longitude': '$longitude',
        'method': '$method',
        'school': '$school',
      },
    );

    try {
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) {
        throw ApiException(
          'The prayer time service has a problem (${response.statusCode}).',
        );
      }
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic>) {
        throw const FormatException('The response is not an object');
      }
      return PrayerTimings.fromJson(json, date);
    } on TimeoutException {
      throw const ApiException('The internet connection is too slow.');
    } on FormatException {
      throw const ApiException('The prayer time service sent wrong data.');
    } on ApiException {
      rethrow;
    } catch (_) {
      // For example no internet at all.
      throw const ApiException('No internet connection.');
    }
  }
}
