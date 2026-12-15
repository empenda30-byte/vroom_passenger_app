import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(
    const VroomPassengerApp(),
  );
}

class VroomPassengerApp extends StatelessWidget {
  const VroomPassengerApp({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Vroom Passenger',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const LoginScreen(),
    );
  }
}