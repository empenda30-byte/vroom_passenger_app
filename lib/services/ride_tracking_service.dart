import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'session_service.dart';

class RideTrackingService {
  static const String baseUrl =
      'http://192.168.100.112:8001/api/riderequests/';

  static const Duration requestTimeout =
      Duration(seconds: 15);

  Future<Map<String, dynamic>?> getRide(
    int rideId,
  ) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl$rideId/'),
          )
          .timeout(requestTimeout);

      debugPrint(
        'Passenger Ride Tracking Status: '
        '${response.statusCode}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data is Map<String, dynamic>) {
          return data;
        }
      }

      return null;
    } catch (e) {
      debugPrint(
        'Passenger Ride Tracking Error: $e',
      );

      return null;
    }
  }

  Future<Map<String, dynamic>?> getActiveRide() async {
    try {
      final response = await http
          .get(
            Uri.parse(baseUrl),
          )
          .timeout(requestTimeout);

      debugPrint(
        'Passenger Active Ride Status: '
        '${response.statusCode}',
      );

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body);

      if (data is! List) {
        return null;
      }

      final activeRides = data.where(
        (ride) {
          return ride['passenger_phone'] ==
                  SessionService.phoneNumber &&
              (ride['status'] == 'ASSIGNED' ||
                  ride['status'] == 'ACCEPTED' ||
                  ride['status'] ==
                      'DRIVER_ARRIVING' ||
                  ride['status'] == 'STARTED');
        },
      ).toList();

      if (activeRides.isEmpty) {
        return null;
      }

      activeRides.sort(
        (a, b) => b['id'].compareTo(a['id']),
      );

      final activeRide = activeRides.first;

      if (activeRide is Map<String, dynamic>) {
        return activeRide;
      }

      return null;
    } catch (e) {
      debugPrint(
        'Passenger Active Ride Error: $e',
      );

      return null;
    }
  }
}