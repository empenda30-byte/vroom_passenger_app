import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../services/passenger_location_service.dart';
import '../services/request_ride_service.dart';
import '../services/session_service.dart';

import 'pickup_map_screen.dart';
import 'destination_map_screen.dart';
import 'ride_tracking_screen.dart';

class RequestRideScreen extends StatefulWidget {
  const RequestRideScreen({super.key});

  @override
  State<RequestRideScreen> createState() =>
      _RequestRideScreenState();
}

class _RequestRideScreenState
    extends State<RequestRideScreen> {
  final TextEditingController destinationController =
      TextEditingController();

  final PassengerLocationService locationService =
      PassengerLocationService();

  String selectedVehicle = 'TAXI';

  double? passengerLatitude;
  double? passengerLongitude;
  double? passengerAccuracy;

  LatLng? confirmedPickupPosition;
  LatLng? confirmedDestinationPosition;

  bool isGettingLocation = false;
  bool isRequestingRide = false;

  String locationMessage =
      'Detecting your current location...';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        detectPassengerLocation();
      }
    });
  }

  @override
  void dispose() {
    destinationController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // DETECT PASSENGER LOCATION
  // --------------------------------------------------

  Future<void> detectPassengerLocation() async {
    if (isGettingLocation) return;

    setState(() {
      isGettingLocation = true;
      locationMessage = 'Getting your current location...';
    });

    try {
      final position =
          await locationService.getCurrentLocation();

      if (!mounted) return;

      setState(() {
        passengerLatitude = position.latitude;
        passengerLongitude = position.longitude;
        passengerAccuracy = position.accuracy;

        locationMessage =
            'Current location detected successfully';

        isGettingLocation = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        passengerLatitude = null;
        passengerLongitude = null;
        passengerAccuracy = null;

        locationMessage =
            'Unable to detect location: $e';

        isGettingLocation = false;
      });
    }
  }

  // --------------------------------------------------
  // CONFIRM PICKUP ON GOOGLE MAPS
  // --------------------------------------------------

  Future<void> openPickupMap() async {
    if (isRequestingRide) return;

    final latitude = passengerLatitude;
    final longitude = passengerLongitude;

    final LatLng? initialPosition =
        confirmedPickupPosition ??
            (latitude != null && longitude != null
                ? LatLng(latitude, longitude)
                : null);

    if (initialPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please wait for GPS detection '
            'or refresh your location.',
          ),
        ),
      );
      return;
    }

    final LatLng? selectedPosition =
        await Navigator.push<LatLng>(
      context,
      MaterialPageRoute<LatLng>(
        builder: (context) => PickupMapScreen(
          initialPosition: initialPosition,
        ),
      ),
    );

    if (!mounted || selectedPosition == null) return;

    setState(() {
      confirmedPickupPosition = selectedPosition;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Pickup location confirmed successfully',
        ),
      ),
    );
  }

  // --------------------------------------------------
  // CONFIRM DESTINATION ON GOOGLE MAPS
  // --------------------------------------------------

  Future<void> openDestinationMap() async {
    if (isRequestingRide) return;

    final LatLng? initialPosition =
        confirmedDestinationPosition ??
            confirmedPickupPosition;

    if (initialPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please confirm your pickup location first.',
          ),
        ),
      );
      return;
    }

    final LatLng? selectedPosition =
        await Navigator.push<LatLng>(
      context,
      MaterialPageRoute<LatLng>(
        builder: (context) => DestinationMapScreen(
          initialPosition: initialPosition,
        ),
      ),
    );

    if (!mounted || selectedPosition == null) return;

    setState(() {
      confirmedDestinationPosition = selectedPosition;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Destination confirmed successfully',
        ),
      ),
    );
  }

  // --------------------------------------------------
  // VALIDATE PICKUP AND DESTINATION
  // --------------------------------------------------

  bool locationsAreDifferent() {
    final pickup = confirmedPickupPosition;
    final destination = confirmedDestinationPosition;

    if (pickup == null || destination == null) {
      return false;
    }

    const tolerance = 0.0000001;

    final latitudeDifference =
        (pickup.latitude - destination.latitude).abs();

    final longitudeDifference =
        (pickup.longitude - destination.longitude).abs();

    return latitudeDifference > tolerance ||
        longitudeDifference > tolerance;
  }

  // --------------------------------------------------
  // VEHICLE FARE
  // --------------------------------------------------

  double getSelectedFare() {
    if (selectedVehicle == 'BAJAJ') {
      return 10000;
    }

    if (selectedVehicle == 'BODA') {
      return 5000;
    }

    return 15000;
  }

  // --------------------------------------------------
  // SUBMIT RIDE REQUEST
  // --------------------------------------------------

  Future<void> submitRideRequest() async {
    if (isRequestingRide) return;

    final pickup = confirmedPickupPosition;
    final destinationPosition =
        confirmedDestinationPosition;

    final destination =
        destinationController.text.trim();

    if (pickup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please confirm your pickup location '
            'on Google Maps first.',
          ),
        ),
      );
      return;
    }

    if (destination.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your destination name.',
          ),
        ),
      );
      return;
    }

    if (destinationPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please confirm your destination '
            'on Google Maps first.',
          ),
        ),
      );
      return;
    }

    if (!locationsAreDifferent()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pickup and destination cannot be '
            'the same location. Please move '
            'the destination marker.',
          ),
        ),
      );
      return;
    }

    setState(() {
      isRequestingRide = true;
    });

    try {
      // Destination coordinates are confirmed
      // locally. We will send them to Django
      // after updating the backend and service.

      final rideId =
          await RequestRideService.requestRide(
        passengerName:
            SessionService.passengerName ?? '',
        passengerPhone:
            SessionService.phoneNumber ?? '',

        pickupLocation: 'GPS Pickup Location',

               pickupLatitude: pickup.latitude,
        pickupLongitude: pickup.longitude,

        destination: destination,

        destinationLatitude: destinationPosition.latitude,
        destinationLongitude: destinationPosition.longitude,

        vehicleType: selectedVehicle,

        distanceKm: 5.0,
        estimatedFare: getSelectedFare(),
      );

      if (!mounted) return;

      if (rideId != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RideTrackingScreen(
              rideId: rideId,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to request ride'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ride request error: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isRequestingRide = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // CURRENT LOCATION CARD
  // --------------------------------------------------

  Widget buildLocationCard() {
    final hasDetectedLocation =
        passengerLatitude != null &&
        passengerLongitude != null;

    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.my_location,
                  color: Colors.blue,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your Current Location',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (isGettingLocation)
              const Center(
                child: CircularProgressIndicator(),
              ),

            const SizedBox(height: 10),

            Text(locationMessage),

            if (hasDetectedLocation) ...[
              const SizedBox(height: 12),

              Text(
                'Latitude: '
                '${passengerLatitude!.toStringAsFixed(7)}',
              ),

              Text(
                'Longitude: '
                '${passengerLongitude!.toStringAsFixed(7)}',
              ),

              if (passengerAccuracy != null)
                Text(
                  'GPS Accuracy: '
                  '${passengerAccuracy!.toStringAsFixed(1)} meters',
                ),
            ],

            if (passengerAccuracy != null &&
                passengerAccuracy! > 50)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'GPS accuracy is low. '
                  'Please adjust your pickup marker '
                  'on the map before confirming.',
                  style: TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: isGettingLocation
                  ? null
                  : detectPassengerLocation,
              icon: const Icon(Icons.refresh),
              label: const Text('REFRESH LOCATION'),
            ),

            const SizedBox(height: 10),

            ElevatedButton.icon(
              onPressed: (hasDetectedLocation ||
                      confirmedPickupPosition != null)
                  ? openPickupMap
                  : null,
              icon: const Icon(Icons.location_on),
              label: const Text(
                'CONFIRM PICKUP ON MAP',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // CONFIRMED PICKUP CARD
  // --------------------------------------------------

  Widget buildConfirmedPickupCard() {
    final pickup = confirmedPickupPosition;

    if (pickup == null) {
      return const SizedBox.shrink();
    }

    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pickup Location Confirmed',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              'Pickup Latitude: '
              '${pickup.latitude.toStringAsFixed(7)}',
            ),

            Text(
              'Pickup Longitude: '
              '${pickup.longitude.toStringAsFixed(7)}',
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: openPickupMap,
              icon: const Icon(Icons.edit_location),
              label: const Text('ADJUST PICKUP'),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // CONFIRMED DESTINATION CARD
  // --------------------------------------------------

  Widget buildConfirmedDestinationCard() {
    final destination =
        confirmedDestinationPosition;

    if (destination == null) {
      return const SizedBox.shrink();
    }

    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.red,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Destination Confirmed',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              'Destination Latitude: '
              '${destination.latitude.toStringAsFixed(7)}',
            ),

            Text(
              'Destination Longitude: '
              '${destination.longitude.toStringAsFixed(7)}',
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: openDestinationMap,
              icon: const Icon(Icons.edit_location),
              label: const Text(
                'ADJUST DESTINATION',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // VEHICLE CARD
  // --------------------------------------------------

  Widget buildVehicleCard({
    required String vehicle,
    required String title,
    required String description,
    required String price,
    required IconData icon,
    required Color iconColor,
  }) {
    final isSelected = selectedVehicle == vehicle;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedVehicle = vehicle;
          });
        },
        child: Card(
          color: isSelected
              ? Colors.blue.shade100
              : Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 20,
              horizontal: 8,
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 40,
                  color: iconColor,
                ),

                const SizedBox(height: 5),

                Text(title),

                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                Text(price),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
        final canRequestRide =
        confirmedPickupPosition != null &&
        confirmedDestinationPosition != null &&
        locationsAreDifferent() &&
        destinationController.text.trim().isNotEmpty &&
        !isRequestingRide;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Ride'),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildLocationCard(),

            const SizedBox(height: 15),

            buildConfirmedPickupCard(),

            const SizedBox(height: 15),

            TextField(
              controller: destinationController,
              onChanged: (_) {
                setState(() {});
              },
              decoration: const InputDecoration(
                labelText: 'Destination',
                hintText: 'Enter your destination name',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed:
                  confirmedPickupPosition != null
                      ? openDestinationMap
                      : null,
              icon: const Icon(Icons.map),
              label: const Text(
                'SELECT DESTINATION ON MAP',
              ),
            ),

            const SizedBox(height: 15),

            buildConfirmedDestinationCard(),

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
                buildVehicleCard(
                  vehicle: 'TAXI',
                  title: 'Taxi',
                  description: 'Comfort',
                  price: 'TZS 15,000',
                  icon: Icons.local_taxi,
                  iconColor: Colors.amber,
                ),

                buildVehicleCard(
                  vehicle: 'BAJAJ',
                  title: 'Bajaj',
                  description: 'Affordable',
                  price: 'TZS 10,000',
                  icon: Icons.electric_rickshaw,
                  iconColor: Colors.green,
                ),

                buildVehicleCard(
                  vehicle: 'BODA',
                  title: 'Boda',
                  description: 'Fastest',
                  price: 'TZS 5,000',
                  icon: Icons.two_wheeler,
                  iconColor: Colors.red,
                ),
              ],
            ),

            const SizedBox(height: 25),

            ElevatedButton(
              onPressed: canRequestRide
                  ? submitRideRequest
                  : null,
              child: isRequestingRide
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('CONFIRM RIDE'),
            ),
          ],
        ),
      ),
    );
  }
}