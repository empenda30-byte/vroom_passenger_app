import 'dart:convert';
import 'package:http/http.dart' as http;

class RegisterService {

  static const String registerUrl =
      'http://127.0.0.1:8000/api/passengers/';

  Future<bool> register({
    required String fullName,
    required String phoneNumber,
    required String email,
    required String homeAddress,
    required String password,
  }) async {

    try {

      final response = await http.post(
        Uri.parse(registerUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'full_name': fullName,
          'phone_number': phoneNumber,
          'email': email,
          'home_address': homeAddress,
          'password': password,
          'status': 'ACTIVE',
        }),
      );

      return response.statusCode == 201;

    } catch (e) {

      print(e);
      return false;
    }
  }
}