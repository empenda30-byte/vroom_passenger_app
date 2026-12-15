import 'dart:convert';
import 'package:http/http.dart' as http;

import 'session_service.dart';

class RideTrackingService {
  static const String baseUrl =
      'http://127.0.0.1:8000/api/riderequests/';

  Future<Map<String, dynamic>?> getRide(
    int rideId,
  ) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl$rideId/'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }

Future<Map<String, dynamic>?> getActiveRide() async {

  try {

    final response = await http.get(
      Uri.parse(baseUrl),
    );

    if (response.statusCode != 200) {
      return null;
    }

    final List rides =
        jsonDecode(response.body);

    final activeRides = rides.where(
      (ride) {

        return ride['passenger_phone'] ==
                SessionService.phoneNumber &&
            (
              ride['status'] ==
                  'ASSIGNED' ||
              ride['status'] ==
                  'ACCEPTED' ||
              ride['status'] ==
                  'DRIVER_ARRIVING' ||
              ride['status'] ==
                  'STARTED'
            );

      },
    ).toList();

    if (activeRides.isEmpty) {

  return null;
}

    activeRides.sort(
      (a, b) =>
          b['id'].compareTo(
            a['id'],
          ),
    );

    return activeRides.first;

  } catch (e) {

    print(e);
    return null;
  }
}

}