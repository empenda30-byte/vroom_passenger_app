import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapTestScreen extends StatelessWidget {
  const MapTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vroom Google Maps Test'),
        backgroundColor: Colors.blue,
      ),
      body: const GoogleMap(
        initialCameraPosition: CameraPosition(
          target: LatLng(
            -5.0191,
            32.8114,
          ),
          zoom: 14,
        ),
        zoomControlsEnabled: true,
        mapType: MapType.normal,
      ),
    );
  }
}