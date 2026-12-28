import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class DestinationMapScreen extends StatefulWidget {
  const DestinationMapScreen({
    super.key,
    required this.initialPosition,
  });

  final LatLng initialPosition;

  @override
  State<DestinationMapScreen> createState() =>
      _DestinationMapScreenState();
}

class _DestinationMapScreenState
    extends State<DestinationMapScreen> {
  late LatLng selectedPosition;

  @override
  void initState() {
    super.initState();
    selectedPosition = widget.initialPosition;
  }

  void updateDestinationPosition(LatLng position) {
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

  void confirmDestination() {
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
          'Confirm Destination',
        ),
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Tap the map or drag the red marker '
              'to select your exact destination.',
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
                zoom: 15,
              ),

              mapType: MapType.normal,

              zoomControlsEnabled: true,
              zoomGesturesEnabled: true,
              scrollGesturesEnabled: true,

              onTap: updateDestinationPosition,

              markers: {
                Marker(
                  markerId:
                      const MarkerId('destination'),

                  position: selectedPosition,

                  draggable: true,

                  onDragEnd: updateDestinationPosition,

                  infoWindow: const InfoWindow(
                    title: 'Destination',
                    snippet:
                        'Selected passenger destination',
                  ),

                  icon:
                      BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueRed,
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
                  'Selected Destination Coordinates',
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
                  onPressed: confirmDestination,

                  icon: const Icon(
                    Icons.check_circle,
                  ),

                  label: const Text(
                    'CONFIRM DESTINATION',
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