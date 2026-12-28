import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class GoogleRoutesService {
  static const String baseUrl =
      'http://192.168.100.112:8001/api';

  static const Duration requestTimeout =
      Duration(seconds: 20);

  Future<Map<String, dynamic>?> getDriverRoute(
    int rideId,
  ) async {
    try {
      final url = Uri.parse(
        '$baseUrl/rides/$rideId/route/',
      );

      final response = await http
          .get(url)
          .timeout(requestTimeout);

      debugPrint(
        'Google Routes API Status: '
        '${response.statusCode}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data is Map<String, dynamic>) {
          return data;
        }
      }

      debugPrint(
        'Google Routes API returned '
        '${response.statusCode}',
      );

      return null;
    } catch (e) {
      debugPrint(
        'Google Routes Service Error: $e',
      );

      return null;
    }
  }
}