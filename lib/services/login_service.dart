import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class LoginService {
  static const String loginUrl =
      'http://192.168.100.112:8001/api/passenger-login/';

  static const Duration requestTimeout =
      Duration(seconds: 15);

  Future<Map<String, dynamic>> login({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      debugPrint('Passenger Login: Starting request');
      debugPrint('Passenger Login URL: $loginUrl');

      final response = await http
          .post(
            Uri.parse(loginUrl),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'phone_number': phoneNumber,
              'password': password,
            }),
          )
          .timeout(requestTimeout);

      debugPrint(
        'Passenger Login Status: ${response.statusCode}',
      );

      final data = jsonDecode(response.body);

      if (data is Map<String, dynamic>) {
        return data;
      }

      return {
        'success': false,
        'message': 'Unexpected response from server',
      };
    } catch (e) {
      debugPrint('Passenger Login Error: $e');

      return {
        'success': false,
        'message': 'Connection error: $e',
      };
    }
  }
}