import 'package:flutter/material.dart';
import '../services/request_ride_service.dart';
import '../services/session_service.dart';
import 'ride_tracking_screen.dart';
class RequestRideScreen extends StatefulWidget {
  const RequestRideScreen({super.key});

  @override
  State<RequestRideScreen> createState() =>
      _RequestRideScreenState();
}

class _RequestRideScreenState
    extends State<RequestRideScreen> {

  final TextEditingController
      pickupController =
          TextEditingController();

  final TextEditingController
      destinationController =
          TextEditingController();

  String selectedVehicle = 'TAXI';

  @override
  void dispose() {
    pickupController.dispose();
    destinationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Request Ride',
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [

            TextField(
              controller:
                  pickupController,
              decoration:
                  const InputDecoration(
                labelText:
                    'Pickup Location',
                border:
                    OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller:
                  destinationController,
              decoration:
                  const InputDecoration(
                labelText:
                    'Destination',
                border:
                    OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

const Center(
  child: Text(
    'Choose your ride',
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
    ),
  ),
),

const SizedBox(height: 15),

Row(
  children: [

    Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedVehicle = 'TAXI';
          });
        },
        child: Card(
          color: selectedVehicle == 'TAXI'
              ? Colors.blue.shade100
              : Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(
  vertical: 20,
  horizontal: 10,
),
            child: Column(
              children: const [
  Icon(
    Icons.local_taxi,
    size: 40,
    color: Colors.amber,
  ),
  SizedBox(height: 5),
  Text('Taxi'),
  Text(
  'Comfort',
  style: TextStyle(
    fontSize: 12,
    color: Colors.black54,
    fontWeight: FontWeight.w500,
  ),
),

  Text('TZS 15,000'),
],
            ),
          ),
        ),
      ),
    ),

    Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedVehicle = 'BAJAJ';
          });
        },
        child: Card(
          color: selectedVehicle == 'BAJAJ'
              ? Colors.blue.shade100
              : Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(
  vertical: 20,
  horizontal: 10,
),
            child: Column(
              children: const [
  Icon(
    Icons.electric_rickshaw,
    size: 40,
    color: Colors.green,
  ),
  SizedBox(height: 5),
  Text('Bajaj'),
  Text(
    'Affordable',
    style: TextStyle(
      fontSize: 12,
      color: Colors.black54,
      fontWeight: FontWeight.w500,
    ),
),
  Text('TZS 10,000'),
],
            ),
          ),
        ),
      ),
    ),

    Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedVehicle = 'BODA';
          });
        },
        child: Card(
          color: selectedVehicle == 'BODA'
              ? Colors.blue.shade100
              : Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(
  vertical: 20,
  horizontal: 10,
),
            child: Column(
              children: const [
  Icon(
    Icons.two_wheeler,
    size: 40,
    color: Colors.red,
  ),
  SizedBox(height: 5),
  Text('Boda'),
  Text(
    'Fastest',
    style: TextStyle(
      fontSize: 12,
      color: Colors.black54,
      fontWeight: FontWeight.w500,
    ),
),
  Text('TZS 5,000'),
],
            ),
          ),
        ),
      ),
    ),
  ],
),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
  onPressed: () async {
    if (pickupController.text.trim().isEmpty ||
        destinationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter pickup and destination',
          ),
        ),
      );
      return;
    }

    double fare = 15000;

    if (selectedVehicle == 'BAJAJ') {
      fare = 10000;
    } else if (selectedVehicle == 'BODA') {
      fare = 5000;
    }

    print('Pickup: ${pickupController.text}');
print('Destination: ${destinationController.text}');
print('Vehicle: $selectedVehicle');

final rideId =
    await RequestRideService.requestRide(
  passengerName:
      SessionService.passengerName ?? '',
  passengerPhone:
      SessionService.phoneNumber ?? '',
  pickupLocation:
      pickupController.text.trim(),
  destination:
      destinationController.text.trim(),
  vehicleType: selectedVehicle,
  distanceKm: 5.0,
  estimatedFare: fare,
);

print('Ride ID: $rideId');

    if (rideId != null) {
      Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) =>
        RideTrackingScreen(
      rideId: rideId,
    ),
  ),
);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to request ride',
          ),
        ),
      );
    }
  },
  child: const Text(
    'REQUEST RIDE',
  ),
),
            ),
          ],
        ),
      ),
    );
  }
}