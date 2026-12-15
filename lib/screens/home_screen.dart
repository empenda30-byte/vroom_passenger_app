import '../services/session_service.dart';
import '../services/ride_tracking_service.dart';

import 'login_screen.dart';
import 'request_ride_screen.dart';
import 'trip_history_screen.dart';
import 'ride_tracking_screen.dart';
import 'profile_screen.dart';

import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() =>
      _HomeScreenState();
}

class _HomeScreenState
    extends State<HomeScreen> {

  @override
void initState() {
  super.initState();
}

  Future<void> checkActiveRide() async {

    final activeRide =
        await RideTrackingService()
            .getActiveRide();

    if (activeRide == null) {
      return;
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            RideTrackingScreen(
          rideId: activeRide['id'],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Passenger Home',
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [

            const SizedBox(height: 20),

            const Icon(
              Icons.local_taxi,
              size: 100,
              color: Colors.blue,
            ),

            const SizedBox(height: 20),

            Text(
              'Welcome ${SessionService.passengerName ?? ''}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight:
                    FontWeight.bold,
              ),
            ),

            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const RequestRideScreen(),
                    ),
                  );

                },
                child: const Text(
                  'REQUEST RIDE',
                ),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const TripHistoryScreen(),
                    ),
                  );

                },
                child: const Text(
                  'MY TRIPS',
                ),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const ProfileScreen(),
                    ),
                  );

                },
                child: const Text(
                  'PROFILE',
                ),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      Colors.red,
                ),
                onPressed: () {

                  SessionService.passengerId =
                      null;

                  SessionService.passengerName =
                      null;

                  SessionService.phoneNumber =
                      null;

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const LoginScreen(),
                    ),
                    (route) => false,
                  );

                },
                child: const Text(
                  'LOGOUT',
                  style: TextStyle(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}