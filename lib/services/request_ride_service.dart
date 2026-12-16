import 'dart:convert';
import 'package:http/http.dart' as http;

class RequestRideService {
  static const String requestRideUrl =
    'http://127.0.0.1:8000/api/riderequests/';

  static Future<int?> requestRide({
    required String passengerName,
    required String passengerPhone,
    required String pickupLocation,
    required String destination,
    required String vehicleType,
    required double distanceKm,
    required double estimatedFare,
  }) async {
    try {
      
print(jsonEncode({
  'passenger_name': passengerName,
  'passenger_phone': passengerPhone,
  'pickup_location': pickupLocation,
  'destination': destination,
  'vehicle_type': vehicleType,
  'distance_km': distanceKm,
  'estimated_fare': estimatedFare,
}));

      final response = await http.post(
        Uri.parse(requestRideUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'passenger_name': passengerName,
          'passenger_phone': passengerPhone,
          'pickup_location': pickupLocation,
          'destination': destination,
          'vehicle_type': vehicleType,
          'distance_km': distanceKm,
          'estimated_fare': estimatedFare,
        }),
      );

print('Status Code: ${response.statusCode}');
print('Response Body: ${response.body}');


      print(response.body);

      if (response.statusCode == 201 ||
    response.statusCode == 200) {

  final data = jsonDecode(
    response.body,
  );

  return data['id'];
}

return null;
    } catch (e) {
  print('Request Ride Error: $e');
  return null;
}

  }

  static Future<bool> cancelRide(
    int rideId,
  ) async {

    try {

      final response = await http.post(
        Uri.parse(
          'http://127.0.0.1:8000/api/cancel-ride/',
        ),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'ride_id': rideId,
        }),
      );

      if (response.statusCode == 200) {

        final data = jsonDecode(
          response.body,
        );

        return data['success'] == true;
      }

      return false;

    } catch (e) {

      print(
        'Cancel Ride Error: $e',
      );

      return false;
    }
  }
}
