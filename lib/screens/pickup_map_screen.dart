import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class PickupMapScreen extends StatefulWidget {
  const PickupMapScreen({
    super.key,
    required this.initialPosition,
  });

  final LatLng initialPosition;

  @override
  State<PickupMapScreen> createState() =>
      _PickupMapScreenState();
}

class _PickupMapScreenState
    extends State<PickupMapScreen> {

  late LatLng selectedPosition;

  @override
  void initState() {
    super.initState();

    selectedPosition = widget.initialPosition;
  }

  void updatePickupPosition(LatLng position) {
    if (!position.latitude.isFinite ||
        !position.longitude.isFinite ||
        position.latitude < -90 ||
        position.latitude > 90 ||
        position.longitude < -180 ||
        position.longitude > 180) {
      return;
    }

    setState(() {
      selectedPosition = position;
    });
  }

  void confirmPickup() {
    Navigator.pop<LatLng>(
      context,
      selectedPosition,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Confirm Pickup Location',
        ),
      ),

      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Tap the map or drag the green marker '
              'to select your exact pickup point.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          Expanded(
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: widget.initialPosition,
                zoom: 17,
              ),

              mapType: MapType.normal,

              zoomControlsEnabled: true,

              zoomGesturesEnabled: true,

              scrollGesturesEnabled: true,

              onTap: updatePickupPosition,

              markers: {
                Marker(
                  markerId:
                      const MarkerId('pickup'),

                  position: selectedPosition,

                  draggable: true,

                  onDragEnd: updatePickupPosition,

                  infoWindow: const InfoWindow(
                    title: 'Pickup Location',
                    snippet:
                        'Selected passenger pickup point',
                  ),

                  icon:
                      BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueGreen,
                  ),
                ),
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Selected Pickup Coordinates',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  'Latitude: '
                  '${selectedPosition.latitude.toStringAsFixed(7)}',
                ),

                Text(
                  'Longitude: '
                  '${selectedPosition.longitude.toStringAsFixed(7)}',
                ),

                const SizedBox(height: 15),

                ElevatedButton.icon(
                  onPressed: confirmPickup,

                  icon: const Icon(
                    Icons.check_circle,
                  ),

                  label: const Text(
                    'CONFIRM PICKUP',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}