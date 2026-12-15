import 'dart:convert';

import 'package:http/http.dart' as http;

class DriverRatingService {
  static const String baseUrl =
      'http://127.0.0.1:8000/api/driver-ratings/';

  static Future<bool> submitRating({
    required String driverName,
    required String passengerName,
    required int tripId,
    required int rating,
    String comment = '',
  }) async {
    try {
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

      return response.statusCode == 201;
    } catch (e) {
      print(e);
      return false;
    }
  }
}