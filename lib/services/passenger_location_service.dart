import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class PassengerLocationService {
  static const Duration locationTimeout =
      Duration(seconds: 8);

  Future<Position> getCurrentLocation() async {
    try {
      debugPrint(
        'Passenger GPS: Starting location detection',
      );

      // Check whether location services are enabled.
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled()
              .timeout(locationTimeout);

      if (!serviceEnabled) {
        throw Exception(
          'Location services are disabled. '
          'Please enable location services.',
        );
      }

      // Check existing location permission.
      LocationPermission permission =
          await Geolocator.checkPermission()
              .timeout(locationTimeout);

      // Request permission if necessary.
      if (permission == LocationPermission.denied) {
        permission =
            await Geolocator.requestPermission()
                .timeout(locationTimeout);
      }

      if (permission == LocationPermission.denied) {
        throw Exception(
          'Location permission was denied.',
        );
      }

      if (permission ==
          LocationPermission.deniedForever) {
        throw Exception(
          'Location permission is permanently denied. '
          'Please enable it in your device settings.',
        );
      }

      // Request the current location only once.
      final Position position =
          await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      ).timeout(locationTimeout);

      // Validate coordinates.
      if (!position.latitude.isFinite ||
          !position.longitude.isFinite ||
          position.latitude < -90 ||
          position.latitude > 90 ||
          position.longitude < -180 ||
          position.longitude > 180) {
        throw Exception(
          'GPS returned invalid coordinates.',
        );
      }

      debugPrint(
        'Passenger Latitude: ${position.latitude}',
      );

      debugPrint(
        'Passenger Longitude: ${position.longitude}',
      );

      debugPrint(
        'Passenger GPS Accuracy: '
        '${position.accuracy} meters',
      );

      if (position.accuracy > 50) {
        debugPrint(
          'WARNING: GPS accuracy is low. '
          'Passenger should confirm pickup on the map.',
        );
      }

      return position;
    } on TimeoutException {
      debugPrint(
        'Passenger GPS: Location request timed out',
      );

      throw Exception(
        'Location detection timed out. '
        'Please refresh or select pickup on the map.',
      );
    } catch (e) {
      debugPrint(
        'Passenger GPS Error: $e',
      );

      rethrow;
    }
  }
}