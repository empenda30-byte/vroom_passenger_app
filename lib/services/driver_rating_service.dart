import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class DriverRatingService {
  static const String baseUrl =
      'http://192.168.100.112:8001/api/driver-ratings/';

  static Future<bool> submitRating({
    required String driverName,
    required String passengerName,
    required int tripId,
    required int rating,
    String comment = '',
  }) async {
    try {
      debugPrint('Submitting driver rating...');
      debugPrint('Rating API URL: $baseUrl');
      debugPrint('Rating Trip ID: $tripId');

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'driver_name': driverName,
          'passenger_name': passengerName,
          'trip_id': tripId,
          'rating': rating,
          'comment': comment,
        }),
      );

      debugPrint(
        'Driver Rating Status: ${response.statusCode}',
      );

      debugPrint(
        'Driver Rating Response: ${response.body}',
      );

      return response.statusCode == 201;
    } catch (e) {
      debugPrint('Driver Rating Error: $e');
      return false;
    }
  }

  static Future<Set<int>> getRatedTripIds() async {
    final response = await http.get(
      Uri.parse(baseUrl),
    );

    debugPrint(
      'Driver Ratings GET Status: ${response.statusCode}',
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Unable to retrieve existing driver ratings',
      );
    }

    final decoded = jsonDecode(response.body);

    final List<dynamic> ratings;

    if (decoded is List) {
      ratings = decoded;
    } else if (decoded is Map && decoded['results'] is List) {
      ratings = decoded['results'] as List<dynamic>;
    } else {
      throw const FormatException(
        'Unexpected driver ratings response',
      );
    }

    final ratedTripIds = <int>{};

    for (final item in ratings) {
      if (item is Map) {
        final tripId = int.tryParse(
          (item['trip_id'] ?? '').toString(),
        );

        if (tripId != null) {
          ratedTripIds.add(tripId);
        }
      }
    }

    debugPrint(
      'Rated trip IDs: $ratedTripIds',
    );

    return ratedTripIds;
  }
}