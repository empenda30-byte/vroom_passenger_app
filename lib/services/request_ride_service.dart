import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class RequestRideService {
  static const String baseUrl =
      'http://192.168.100.112:8001/api/';

  static const Duration requestTimeout =
      Duration(seconds: 15);

  static Future<int?> requestRide({
    required String passengerName,
    required String passengerPhone,
    required String pickupLocation,
    required double pickupLatitude,
    required double pickupLongitude,
    required String destination,
    required double destinationLatitude,
    required double destinationLongitude,
    required String vehicleType,
    required double distanceKm,
    required double estimatedFare,
  }) async {
    try {
      // Validate pickup coordinates.
      if (!pickupLatitude.isFinite ||
          !pickupLongitude.isFinite ||
          pickupLatitude < -90 ||
          pickupLatitude > 90 ||
          pickupLongitude < -180 ||
          pickupLongitude > 180) {
        debugPrint(
          'Passenger Ride Request: Invalid pickup coordinates',
        );
        return null;
      }

      // Validate destination coordinates.
      if (!destinationLatitude.isFinite ||
          !destinationLongitude.isFinite ||
          destinationLatitude < -90 ||
          destinationLatitude > 90 ||
          destinationLongitude < -180 ||
          destinationLongitude > 180) {
        debugPrint(
          'Passenger Ride Request: Invalid destination coordinates',
        );
        return null;
      }

      final requestBody = {
        'passenger_name': passengerName,
        'passenger_phone': passengerPhone,
        'pickup_location': pickupLocation,

        'pickup_latitude':
            pickupLatitude.toStringAsFixed(7),
        'pickup_longitude':
            pickupLongitude.toStringAsFixed(7),

        'destination': destination,
        'destination_latitude':
            destinationLatitude.toStringAsFixed(7),
        'destination_longitude':
            destinationLongitude.toStringAsFixed(7),

        'vehicle_type': vehicleType,
        'distance_km': distanceKm,
        'estimated_fare': estimatedFare,
      };

      debugPrint(
        'Passenger Ride Request: Starting request',
      );

      debugPrint(
        'Pickup Latitude: $pickupLatitude',
      );

      debugPrint(
        'Pickup Longitude: $pickupLongitude',
      );

      debugPrint(
        'Destination Latitude: $destinationLatitude',
      );

      debugPrint(
        'Destination Longitude: $destinationLongitude',
      );

      final response = await http
          .post(
            Uri.parse('${baseUrl}riderequests/'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(requestTimeout);

      debugPrint(
        'Passenger Ride Request Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Passenger Ride Request Response: '
        '${response.body}',
      );

      if (response.statusCode == 201 ||
          response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data is Map<String, dynamic>) {
          final rideId = data['id'];

          if (rideId is int) {
            return rideId;
          }

          if (rideId != null) {
            return int.tryParse(
              rideId.toString(),
            );
          }
        }
      }

      return null;
    } catch (e) {
      debugPrint(
        'Passenger Ride Request Error: $e',
      );
      return null;
    }
  }

  static Future<bool> cancelRide(
    int rideId,
  ) async {
    try {
      debugPrint(
        'Passenger Cancel Ride: $rideId',
      );

      final response = await http
          .post(
            Uri.parse('${baseUrl}cancel-ride/'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'ride_id': rideId,
            }),
          )
          .timeout(requestTimeout);

      debugPrint(
        'Passenger Cancel Ride Status: '
        '${response.statusCode}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data is Map<String, dynamic>) {
          return data['success'] == true;
        }
      }

      return false;
    } catch (e) {
      debugPrint(
        'Passenger Cancel Ride Error: $e',
      );
      return false;
    }
  }
}