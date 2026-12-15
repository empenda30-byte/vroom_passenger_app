import 'package:flutter/material.dart';
import '../services/session_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Passenger Profile',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                const Icon(
                  Icons.person,
                  size: 80,
                  color: Colors.blue,
                ),

                const SizedBox(height: 20),

                Text(
                  'Name: ${SessionService.passengerName ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                  ),
                ),

                const SizedBox(height: 15),

Text(
  'Phone Number: '
  '${SessionService.phoneNumber ?? ''}',
  style: const TextStyle(
    fontSize: 18,
  ),
),

                Text(
                  'Passenger ID: '
                  '${SessionService.passengerId ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                  ),
                ),

                const SizedBox(height: 15),

                const Text(
                  'Status: Active',
                  style: TextStyle(
                    fontSize: 18,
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