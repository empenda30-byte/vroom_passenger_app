import 'package:flutter/material.dart';
import '../services/trip_history_service.dart';
import '../services/session_service.dart';
class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key});

  @override
  State<TripHistoryScreen> createState() =>
      _TripHistoryScreenState();
}

class _TripHistoryScreenState
    extends State<TripHistoryScreen> {

  final TripHistoryService service =
      TripHistoryService();

  List trips = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadTrips();
  }

  Future<void> loadTrips() async {

    var result =
    await service.getTrips();

    if (!mounted) return;

    result.sort(
  (a, b) => b['id'].compareTo(a['id']),
);

result = result.where((trip) {

  return trip['user_name'] ==
      SessionService.passengerName;

}).toList();

result.sort(
  (a, b) => b['id'].compareTo(a['id']),
);

setState(() {
  trips = result;
  isLoading = false;
});
  }

  @override
  Widget build(BuildContext context) {

    if (isLoading) {
      return const Scaffold(
        body: Center(
          child:
              CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Trips',
        ),
      ),

      body: ListView.builder(
        itemCount: trips.length,

        itemBuilder: (context, index) {
          final trip = trips[index];

          return Card(
            margin: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            child: ListTile(
              leading: const Icon(
                Icons.local_taxi,
                color: Colors.blue,
              ),
              title: Text(
                trip['driver_name'].toString(),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${trip['pickup_location']} → '
                    '${trip['destination']}',
                  ),
                  Text(trip['vehicle_type'].toString()),
                  Text('TZS ${trip['fare']}'),
                  Text(trip['status'].toString()),
                  Text(trip['date'].toString()),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}