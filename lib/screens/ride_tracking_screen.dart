import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'trip_completed_screen.dart';
import '../services/request_ride_service.dart';

import '../models/driver.dart';
import '../services/driver_service.dart';
import '../services/ride_tracking_service.dart';

class RideTrackingScreen extends StatefulWidget {
  const RideTrackingScreen({
    super.key,
    required this.rideId,
  });

  final int rideId;

  @override
  State<RideTrackingScreen> createState() =>
      _RideTrackingScreenState();
}

class _RideTrackingScreenState
    extends State<RideTrackingScreen> {

  Timer? refreshTimer;

final RideTrackingService service =
    RideTrackingService();

  String status = 'PENDING';
  String driverName = 'Waiting...';
  String driverPhone = '-';

String driverLatitude = '-';
String driverLongitude = '-';

String pickupLocation = '-';
String destination = '-';
String fare = '-';
String vehicleType = '-';
String distanceKm = '-';

final DriverService driverService =
    DriverService();

  @override
  void initState() {
    super.initState();

    refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (timer) {
        loadRide();
      },
    );

    loadRide();
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> loadRide() async {

  final ride =
      await service.getRide(
    widget.rideId,
  );

  if (ride == null) return;

  if (!mounted) return;

 setState(() {

  final rideStatus =
    ride['status'] ?? 'UNKNOWN';

if (rideStatus == 'ASSIGNED') {
  status = 'Driver Assigned';
} else if (rideStatus == 'ACCEPTED') {
  status = 'Driver Accepted Ride';
} else if (rideStatus == 'DRIVER_ARRIVING') {
  status = 'Driver Is Arriving';
} else if (rideStatus == 'STARTED') {
  status = 'Trip In Progress';
} else if (rideStatus == 'COMPLETED') {

  status = 'Trip Completed';

  WidgetsBinding.instance
      .addPostFrameCallback((_) {

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => TripCompletedScreen(
          driverName: ride['driver_name'] ?? '-',
          vehicleType: ride['vehicle_type'] ?? '-',
          distanceKm: ride['distance_km']?.toString() ?? '-',
          fare: ride['estimated_fare']?.toString() ?? '-',
          tripId: int.parse(ride['id'].toString()),
        ),
      ),
    );

  });

} else {
  status = rideStatus;
}
  driverName =
      ride['driver_name'] ??
          'Waiting for driver...';

  driverPhone =
      ride['driver_phone'] ?? '-';

  pickupLocation =
      ride['pickup_location'] ?? '-';

  destination =
      ride['destination'] ?? '-';

  fare =
      ride['estimated_fare']
          ?.toString() ??
      '-';

  vehicleType =
      ride['vehicle_type'] ?? '-';

  distanceKm =
      ride['distance_km']
          ?.toString() ??
      '-';
});

  final driverId =
    ride['assigned_driver'];

if (driverId != null) {

  final Driver? driver =
      await driverService.getDriver(
    driverId,
  );

  if (driver != null && mounted) {

    setState(() {
      driverLatitude =
          driver.currentLatitude;

      driverLongitude =
          driver.currentLongitude;
    });
  }
}
}

Future<void> callDriver() async {

  if (driverPhone == '-' ||
      driverPhone.isEmpty) {
    return;
  }

  final Uri phoneUri = Uri(
    scheme: 'tel',
    path: driverPhone,
  );

  await launchUrl(phoneUri);
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride Tracking'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [

                const SizedBox(height: 20),

                Text(
                  status,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 30),

                ListTile(
                  leading: const Icon(Icons.person),
                  title: const Text('Driver'),
                  subtitle: Text(driverName),
                ),

                ListTile(
                  leading: const Icon(Icons.phone),
                  title: const Text('Phone'),
                  subtitle: Text(driverPhone),
                ),

                ListTile(
  leading: const Icon(Icons.my_location),
  title: const Text(
    'Pickup Location',
  ),
  subtitle: Text(
    pickupLocation,
  ),
),

ListTile(
  leading: const Icon(Icons.flag),
  title: const Text(
    'Destination',
  ),
  subtitle: Text(
    destination,
  ),
),

ListTile(
  leading: const Icon(Icons.payments),
  title: const Text(
    'Estimated Fare',
  ),
  subtitle: Text(
    '$fare TZS',
  ),
),

ListTile(
  leading: const Icon(Icons.directions_car),
  title: const Text(
    'Vehicle Type',
  ),
  subtitle: Text(
    vehicleType,
  ),
),

ListTile(
  leading: const Icon(Icons.route),
  title: const Text(
    'Distance',
  ),
  subtitle: Text(
    '$distanceKm km',
  ),
),

const SizedBox(height: 20),

ListTile(
  leading: const Icon(Icons.location_on),
  title: const Text(
    'Driver Latitude',
  ),
  subtitle: Text(
    driverLatitude,
  ),
),

ListTile(
  leading: const Icon(Icons.location_on),
  title: const Text(
    'Driver Longitude',
  ),
  subtitle: Text(
    driverLongitude,
  ),
),

ElevatedButton.icon(
  onPressed: callDriver,
  icon: const Icon(Icons.call),
  label: const Text(
    'CALL DRIVER',
  ),
),

const SizedBox(height: 10),

ElevatedButton.icon(
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.red,
  ),
  onPressed: () async {

    final success =
        await RequestRideService.cancelRide(
      widget.rideId,
    );

    if (!mounted) return;

    if (success) {

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Ride cancelled successfully',
          ),
        ),
      );

      Navigator.pop(context);

    } else {

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to cancel ride',
          ),
        ),
      );
    }
  },
  icon: const Icon(
    Icons.cancel,
    color: Colors.white,
  ),
  label: const Text(
    'CANCEL RIDE',
    style: TextStyle(
      color: Colors.white,
    ),
  ),
),

              ],
            ),
          ),
        ),
      ),
    );
  }
}