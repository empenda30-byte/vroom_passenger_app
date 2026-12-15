import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/driver.dart';

class DriverService {
  static const String baseUrl =
      'http://127.0.0.1:8000/api/drivers/';

  Future<Driver?> getDriver(
    int driverId,
  ) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$baseUrl$driverId/',
        ),
      );

      if (response.statusCode == 200) {
        return Driver.fromJson(
          jsonDecode(response.body),
        );
      }

      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }
}
