import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/driver.dart';

class DriverService {
  static const String baseUrl =
      'http://192.168.100.112:8001/api/drivers/';

  static const Duration requestTimeout =
      Duration(seconds: 15);

  Future<Driver?> getDriver(
    int driverId,
  ) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl$driverId/'),
          )
          .timeout(requestTimeout);

      debugPrint(
        'Passenger Driver API Status: ${response.statusCode}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final driver = Driver.fromJson(data);

        debugPrint(
          'Passenger Driver Latitude: '
          '${driver.currentLatitude}',
        );

        debugPrint(
          'Passenger Driver Longitude: '
          '${driver.currentLongitude}',
        );

        return driver;
      }

      debugPrint(
        'Passenger Driver API Error: '
        '${response.statusCode}',
      );

      return null;
    } catch (e) {
      debugPrint(
        'Passenger Driver Service Error: $e',
      );

      return null;
    }
  }
}