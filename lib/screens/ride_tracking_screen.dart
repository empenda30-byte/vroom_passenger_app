import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/driver.dart';
import '../services/driver_service.dart';
import '../services/ride_tracking_service.dart';
import '../services/request_ride_service.dart';

import 'trip_completed_screen.dart';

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
    extends State<RideTrackingScreen>
    with SingleTickerProviderStateMixin {

  Timer? refreshTimer;

  final RideTrackingService service =
      RideTrackingService();

  final DriverService driverService =
      DriverService();

  GoogleMapController? mapController;

  late AnimationController markerAnimationController;

  LatLng? driverPosition;
  LatLng? animationStartPosition;
  LatLng? animationEndPosition;

  bool isLoadingRide = false;
  bool isCancelling = false;
  bool isNavigating = false;

  String rideStatus = 'PENDING';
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

  @override
  void initState() {
    super.initState();

    markerAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    markerAnimationController.addListener(
      updateMarkerAnimation,
    );

    loadRide();

    refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (timer) {
        loadRide();
      },
    );
  }

  @override
  void dispose() {
    refreshTimer?.cancel();

    markerAnimationController.dispose();

    mapController?.dispose();

    super.dispose();
  }

  double? parseCoordinate(dynamic value) {
    if (value == null) {
      return null;
    }

    final coordinate = double.tryParse(
      value.toString(),
    );

    if (coordinate == null ||
        !coordinate.isFinite) {
      return null;
    }

    return coordinate;
  }

  bool validCoordinates(
    double latitude,
    double longitude,
  ) {
    return latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }

  void updateMarkerAnimation() {
    final start = animationStartPosition;
    final end = animationEndPosition;

    if (!mounted ||
        start == null ||
        end == null) {
      return;
    }

    final progress = Curves.easeInOut.transform(
      markerAnimationController.value,
    );

    final latitude = start.latitude +
        (end.latitude - start.latitude) * progress;

    final longitude = start.longitude +
        (end.longitude - start.longitude) * progress;

    setState(() {
      driverPosition = LatLng(
        latitude,
        longitude,
      );
    });
  }

  void animateDriverMarker(LatLng newPosition) {
    if (!mounted) {
      return;
    }

    final currentPosition = driverPosition;

    if (currentPosition == null) {
      setState(() {
        driverPosition = newPosition;
      });

      return;
    }

    if (currentPosition == newPosition) {
      return;
    }

    markerAnimationController.stop();

    animationStartPosition = currentPosition;
    animationEndPosition = newPosition;

    markerAnimationController.forward(
      from: 0,
    );
  }

  Future<void> loadRide() async {
    if (isLoadingRide ||
        isNavigating ||
        isCancelling) {
      return;
    }

    isLoadingRide = true;

    try {
      final ride = await service.getRide(
        widget.rideId,
      );

      if (ride == null || !mounted) {
        return;
      }

      final currentStatus =
          ride['status']?.toString() ??
              'UNKNOWN';

      if (currentStatus == 'COMPLETED') {
        isNavigating = true;

        refreshTimer?.cancel();
        markerAnimationController.stop();

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => TripCompletedScreen(
              driverName:
                  ride['driver_name']?.toString() ?? '-',
              vehicleType:
                  ride['vehicle_type']?.toString() ?? '-',
              distanceKm:
                  ride['distance_km']?.toString() ?? '-',
              fare:
                  ride['estimated_fare']?.toString() ?? '-',
              tripId: widget.rideId,
            ),
          ),
        );

        return;
      }

      String displayStatus = currentStatus;

      if (currentStatus == 'ASSIGNED') {
        displayStatus = 'Driver Assigned';
      } else if (currentStatus == 'ACCEPTED') {
        displayStatus = 'Driver Accepted Ride';
      } else if (
          currentStatus == 'DRIVER_ARRIVING') {
        displayStatus = 'Driver Is Arriving';
      } else if (currentStatus == 'STARTED') {
        displayStatus = 'Trip In Progress';
      } else if (currentStatus == 'CANCELLED') {
        displayStatus = 'Ride Cancelled';
      }

      setState(() {
        rideStatus = currentStatus;
        status = displayStatus;

        driverName =
            ride['driver_name']?.toString() ??
                'Waiting for driver...';

        driverPhone =
            ride['driver_phone']?.toString() ?? '-';

        pickupLocation =
            ride['pickup_location']?.toString() ?? '-';

        destination =
            ride['destination']?.toString() ?? '-';

        fare =
            ride['estimated_fare']?.toString() ?? '-';

        vehicleType =
            ride['vehicle_type']?.toString() ?? '-';

        distanceKm =
            ride['distance_km']?.toString() ?? '-';
      });

      if (currentStatus == 'CANCELLED') {
        refreshTimer?.cancel();
        markerAnimationController.stop();
        return;
      }

      final driverId = ride['assigned_driver'];

      if (driverId == null) {
        markerAnimationController.stop();

        if (mounted) {
          setState(() {
            driverPosition = null;
            animationStartPosition = null;
            animationEndPosition = null;
            driverLatitude = '-';
            driverLongitude = '-';
          });
        }

        return;
      }

      final int? parsedDriverId =
          driverId is int
              ? driverId
              : int.tryParse(driverId.toString());

      if (parsedDriverId == null) {
        return;
      }

      final Driver? driver =
          await driverService.getDriver(
        parsedDriverId,
      );

      if (!mounted || driver == null) {
        return;
      }

      final latitude = parseCoordinate(
        driver.currentLatitude,
      );

      final longitude = parseCoordinate(
        driver.currentLongitude,
      );

      if (latitude == null ||
          longitude == null) {
        return;
      }

      if (!validCoordinates(
        latitude,
        longitude,
      )) {
        return;
      }

      final newPosition = LatLng(
        latitude,
        longitude,
      );

      final previousTarget = animationEndPosition ??
          driverPosition;

      setState(() {
        driverLatitude = latitude.toString();
        driverLongitude = longitude.toString();
      });

      if (previousTarget != newPosition) {
        animateDriverMarker(newPosition);

        final controller = mapController;

        if (controller != null) {
          try {
            await controller.animateCamera(
              CameraUpdate.newLatLng(
                newPosition,
              ),
            );
          } catch (e) {
            debugPrint(
              'Map camera update error: $e',
            );
          }
        }
      }
    } catch (e) {
      debugPrint(
        'Ride tracking error: $e',
      );
    } finally {
      isLoadingRide = false;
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

    try {
      await launchUrl(phoneUri);
    } catch (e) {
      debugPrint(
        'Call driver error: $e',
      );
    }
  }

  Future<void> cancelRide() async {
    if (isCancelling) {
      return;
    }

    final shouldCancel =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel Ride'),
          content: const Text(
            'Are you sure you want to cancel this ride?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('NO'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text('YES, CANCEL'),
            ),
          ],
        );
      },
    );

    if (shouldCancel != true || !mounted) {
      return;
    }

    setState(() {
      isCancelling = true;
    });

    bool success = false;

    try {
      success = await RequestRideService.cancelRide(
        widget.rideId,
      );
    } catch (e) {
      debugPrint(
        'Cancel ride error: $e',
      );
    }

    if (!mounted) {
      return;
    }

    setState(() {
      isCancelling = false;
    });

    if (success) {
      refreshTimer?.cancel();
      markerAnimationController.stop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ride cancelled successfully',
          ),
        ),
      );

      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to cancel ride',
          ),
        ),
      );

      loadRide();
    }
  }

  Widget buildDriverMap() {
    final position = driverPosition;

    if (position == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(
                Icons.location_off,
                size: 40,
                color: Colors.grey,
              ),
              SizedBox(height: 10),
              Text(
                'Waiting for driver location...',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Live Driver Location',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        SizedBox(
          height: 300,
          width: double.infinity,
          child: ClipRRect(
            borderRadius:
                BorderRadius.circular(12),
            child: GoogleMap(
              initialCameraPosition:
                  CameraPosition(
                target: position,
                zoom: 15,
              ),

              markers: {
                Marker(
                  markerId:
                      const MarkerId('driver'),
                  position: position,
                  infoWindow: InfoWindow(
                    title: driverName,
                    snippet: 'Driver Location',
                  ),
                  icon:
                      BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure,
                  ),
                ),
              },

              zoomControlsEnabled: true,

              mapType: MapType.normal,

              onMapCreated: (controller) {
                mapController = controller;
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCancel = !isCancelling &&
        !isNavigating &&
        (rideStatus == 'PENDING' ||
            rideStatus == 'ASSIGNED' ||
            rideStatus == 'ACCEPTED' ||
            rideStatus == 'DRIVER_ARRIVING');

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
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                const SizedBox(height: 20),

                Text(
                  status,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                buildDriverMap(),

                const SizedBox(height: 20),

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
                  leading:
                      const Icon(Icons.my_location),
                  title:
                      const Text('Pickup Location'),
                  subtitle: Text(pickupLocation),
                ),

                ListTile(
                  leading: const Icon(Icons.flag),
                  title: const Text('Destination'),
                  subtitle: Text(destination),
                ),

                ListTile(
                  leading: const Icon(Icons.payments),
                  title: const Text('Estimated Fare'),
                  subtitle: Text('$fare TZS'),
                ),

                ListTile(
                  leading:
                      const Icon(Icons.directions_car),
                  title: const Text('Vehicle Type'),
                  subtitle: Text(vehicleType),
                ),

                ListTile(
                  leading: const Icon(Icons.route),
                  title: const Text('Distance'),
                  subtitle: Text('$distanceKm km'),
                ),

                const SizedBox(height: 20),

                ListTile(
                  leading:
                      const Icon(Icons.location_on),
                  title:
                      const Text('Driver Latitude'),
                  subtitle: Text(driverLatitude),
                ),

                ListTile(
                  leading:
                      const Icon(Icons.location_on),
                  title:
                      const Text('Driver Longitude'),
                  subtitle: Text(driverLongitude),
                ),

                const SizedBox(height: 15),

                ElevatedButton.icon(
                  onPressed: callDriver,
                  icon: const Icon(Icons.call),
                  label: const Text(
                    'CALL DRIVER',
                  ),
                ),

                const SizedBox(height: 10),

                if (canCancel)
                  ElevatedButton.icon(
                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    onPressed: cancelRide,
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

                if (isCancelling)
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child:
                        CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}