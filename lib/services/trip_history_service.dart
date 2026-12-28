import 'dart:convert';
import 'package:http/http.dart' as http;

class TripHistoryService {

  static const String url =
    'http://192.168.100.112:8001/api/triphistory/';

  Future<List<dynamic>> getTrips() async {

    try {

      final response =
          await http.get(
        Uri.parse(url),
      );

      if (response.statusCode == 200) {
        return jsonDecode(
          response.body,
        );
      }

      return [];

    } catch (e) {

      print(e);
      return [];
    }
  }
}