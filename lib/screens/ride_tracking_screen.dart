import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/driver.dart';
import '../services/driver_service.dart';
import '../services/ride_tracking_service.dart';
import '../services/request_ride_service.dart';
import '../services/google_routes_service.dart';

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

  final GoogleRoutesService routesService =
      GoogleRoutesService();

  GoogleMapController? mapController;

  late AnimationController markerAnimationController;

  LatLng? driverPosition;
  LatLng? pickupPosition;
LatLng? destinationPosition;

String routeType = '';

String? loadedRouteStatus;


  LatLng? animationStartPosition;
  LatLng? animationEndPosition;

  BitmapDescriptor? pickupMarkerIcon;
  BitmapDescriptor? driverMarkerIcon;

  List<LatLng> routePoints = [];

  bool isLoadingRide = false;
  bool isLoadingRoute = false;
  bool isCancelling = false;
  bool isNavigating = false;

  DateTime? lastRouteUpdate;

  static const Duration routeRefreshInterval =
      Duration(seconds: 30);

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

  String routeDistance = '-';
  String routeDuration = '-';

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

    loadCustomMarkerIcons();
    loadRide();

    refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => loadRide(),
    );
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    markerAnimationController.dispose();
    mapController?.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // CUSTOM MARKERS
  // --------------------------------------------------

  Future<void> loadCustomMarkerIcons() async {
    try {
      final pickupIcon =
          await BitmapDescriptor.asset(
        const ImageConfiguration(
          size: Size(48, 48),
        ),
        'assets/icons/pickup_marker.png',
        width: 48,
        height: 48,
      );

      final driverIcon =
          await BitmapDescriptor.asset(
        const ImageConfiguration(
          size: Size(48, 48),
        ),
        'assets/icons/driver_marker.png',
        width: 48,
        height: 48,
      );

      if (!mounted) return;

      setState(() {
        pickupMarkerIcon = pickupIcon;
        driverMarkerIcon = driverIcon;
      });
    } catch (e) {
      debugPrint('Marker loading error: $e');
    }
  }

  // --------------------------------------------------
  // COORDINATES
  // --------------------------------------------------

  double? parseCoordinate(dynamic value) {
    if (value == null) return null;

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

  // --------------------------------------------------
  // DRIVER MARKER ANIMATION
  // --------------------------------------------------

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
    if (!mounted) return;

    final currentPosition = driverPosition;

    if (currentPosition == null) {
      setState(() {
        driverPosition = newPosition;
      });
      return;
    }

    if (animationEndPosition == newPosition) {
      return;
    }

    markerAnimationController.stop();

    animationStartPosition = currentPosition;
    animationEndPosition = newPosition;

    markerAnimationController.forward(from: 0);
  }

  // --------------------------------------------------
  // DECODE GOOGLE ROUTE POLYLINE
  // --------------------------------------------------

 List<LatLng> decodePolyline(String encoded) {
  final List<LatLng> points = [];

  int index = 0;
  int latitude = 0;
  int longitude = 0;

  int decodeValue() {
    int result = 0;
    int multiplier = 1;

    while (true) {
      if (index >= encoded.length) {
        throw const FormatException(
          'Invalid encoded polyline',
        );
      }

      final byte = encoded.codeUnitAt(index++) - 63;

      if (byte < 0 || byte > 63) {
        throw const FormatException(
          'Invalid polyline character',
        );
      }

      result += (byte % 32) * multiplier;

      if (byte < 32) {
        break;
      }

      multiplier *= 32;

      if (multiplier > 1125899906842624) {
        throw const FormatException(
          'Invalid polyline value',
        );
      }
    }

    return result.isOdd
        ? -((result + 1) ~/ 2)
        : result ~/ 2;
  }

  while (index < encoded.length) {
    latitude += decodeValue();
    longitude += decodeValue();

    final lat = latitude / 1e5;
    final lng = longitude / 1e5;

    if (!validCoordinates(lat, lng)) {
      throw FormatException(
        'Invalid decoded coordinates: $lat, $lng',
      );
    }

    points.add(LatLng(lat, lng));
  }

  return points;
}

  // --------------------------------------------------
  // FORMAT ROUTE INFORMATION
  // --------------------------------------------------

  String formatRouteDistance(dynamic meters) {
    final value = double.tryParse(
      meters.toString(),
    );

    if (value == null) return '-';

    return '${(value / 1000).toStringAsFixed(2)} km';
  }

  String formatRouteDuration(dynamic duration) {
    final text = duration.toString();

    final seconds = double.tryParse(
      text.replaceAll('s', ''),
    );

    if (seconds == null) return '-';

    final minutes = (seconds / 60).ceil();

    if (minutes < 60) {
      return '$minutes min';
    }

    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    return '${hours}h ${remainingMinutes}min';
  }

  // --------------------------------------------------
  // LOAD DRIVER-TO-PICKUP ROUTE
  // --------------------------------------------------

  Future<void> loadDriverRoute() async {
    if (!mounted ||
    isLoadingRoute ||
    driverPosition == null ||
    (rideStatus == 'STARTED'
        ? destinationPosition == null
        : pickupPosition == null) ||
    rideStatus == 'CANCELLED' ||
    rideStatus == 'COMPLETED') {
  return;
}

    final now = DateTime.now();

    if (lastRouteUpdate != null &&
        now.difference(lastRouteUpdate!) <
            routeRefreshInterval) {
      return;
    }

    isLoadingRoute = true;
    lastRouteUpdate = now;

    try {
      final data = await routesService.getDriverRoute(
        widget.rideId,
      );

      if (!mounted || data == null) return;

// Identify the route returned by Django.
final returnedRouteType =
    data['route_type']?.toString() ?? '';

final expectedRouteType = rideStatus == 'STARTED'
    ? 'DRIVER_TO_DESTINATION'
    : 'DRIVER_TO_PICKUP';

// Ignore a route that does not match the current trip stage.
if (returnedRouteType != expectedRouteType) {
  debugPrint(
    'Route type mismatch: expected $expectedRouteType, '
    'received $returnedRouteType',
  );
  return;
}

      final encoded =
          data['encoded_polyline']?.toString();

          debugPrint(
  'VROOM POLYLINE DEBUG: '
  'length=${encoded?.length}, '
  'first20=${encoded == null ? "null" : encoded.substring(0, encoded.length < 20 ? encoded.length : 20)}',
);

if (encoded != null && encoded.isNotEmpty) {
  debugPrint(
    'VROOM POLYLINE FIRST CHARACTER CODES: '
    '${encoded.codeUnits.take(10).toList()}',
  );
}

      if (encoded == null || encoded.isEmpty) {
        return;
      }

      final decoded = decodePolyline(encoded);

      if (decoded.isEmpty) return;

debugPrint(
  'Route first point: '
  '${decoded.first.latitude}, '
  '${decoded.first.longitude}',
);

debugPrint(
  'Route last point: '
  '${decoded.last.latitude}, '
  '${decoded.last.longitude}',
);

      setState(() {
  routePoints = decoded;
  routeType = returnedRouteType;

        routeDistance = formatRouteDistance(
          data['distance_meters'],
        );

        routeDuration = formatRouteDuration(
          data['duration'],
        );
      });

      debugPrint(
  'Vroom route loaded: ${decoded.length} points',
);

// Automatically display the entire driving route.
await showEntireRoute();

    } catch (e) {
      debugPrint('Route loading error: $e');
    } finally {
      isLoadingRoute = false;
    }
  }

  // --------------------------------------------------
  // SHOW BOTH LOCATIONS
  // --------------------------------------------------

// --------------------------------------------------
// SHOW ENTIRE DRIVING ROUTE ON MAP
// --------------------------------------------------

Future<void> showEntireRoute() async {
  final controller = mapController;

  debugPrint(
    'VROOM CAMERA DEBUG: Show Entire Route called. '
    'Controller available: ${controller != null}, '
    'Route points: ${routePoints.length}',
  );

  if (!mounted || controller == null) return;

  final List<LatLng> positions = [
    ...routePoints,
  ];

  if (driverPosition != null) {
    positions.add(driverPosition!);
  }

  if (rideStatus == 'STARTED') {
    if (destinationPosition != null) {
      positions.add(destinationPosition!);
    }
  } else {
    if (pickupPosition != null) {
      positions.add(pickupPosition!);
    }
  }

  if (positions.isEmpty) return;

  double minLat = positions.first.latitude;
  double maxLat = positions.first.latitude;
  double minLng = positions.first.longitude;
  double maxLng = positions.first.longitude;

  for (final position in positions) {
    minLat = math.min(minLat, position.latitude);
    maxLat = math.max(maxLat, position.latitude);

    minLng = math.min(minLng, position.longitude);
    maxLng = math.max(maxLng, position.longitude);
  }

debugPrint(
  'VROOM CAMERA BOUNDS: '
  'minLat=$minLat, maxLat=$maxLat, '
  'minLng=$minLng, maxLng=$maxLng',
);

  try {
    if (minLat == maxLat && minLng == maxLng) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          positions.first,
          15,
        ),
      );
    } else {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(
            (minLat + maxLat) / 2,
            (minLng + maxLng) / 2,
          ),
          14,
        ),
      );

      debugPrint(
        'VROOM CAMERA TEST: Center and zoom command completed',
      );
    }
  } catch (e) {
    debugPrint('Route camera error: $e');
  }
}

  Future<void> showBothLocations() async {
    final controller = mapController;
    final pickup = pickupPosition;
    final driver = driverPosition;

    if (controller == null || !mounted) return;

    try {
      if (pickup != null && driver != null) {
        final southwest = LatLng(
          math.min(
            pickup.latitude,
            driver.latitude,
          ),
          math.min(
            pickup.longitude,
            driver.longitude,
          ),
        );

        final northeast = LatLng(
          math.max(
            pickup.latitude,
            driver.latitude,
          ),
          math.max(
            pickup.longitude,
            driver.longitude,
          ),
        );

        if (southwest == northeast) {
          await controller.animateCamera(
            CameraUpdate.newLatLngZoom(
              pickup,
              15,
            ),
          );
        } else {
          await controller.animateCamera(
            CameraUpdate.newLatLngBounds(
              LatLngBounds(
                southwest: southwest,
                northeast: northeast,
              ),
              60,
            ),
          );
        }
      } else {
        final position = pickup ?? driver;

        if (position != null) {
          await controller.animateCamera(
            CameraUpdate.newLatLngZoom(
              position,
              15,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Map camera error: $e');
    }
  }

  // --------------------------------------------------
  // LOAD RIDE
  // --------------------------------------------------

  Future<void> loadRide() async {
debugPrint(
  'VROOM DEBUG: Tracking Ride ID = ${widget.rideId}',
);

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

      if (ride == null || !mounted) return;

      final currentStatus =
          ride['status']?.toString() ?? 'UNKNOWN';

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
      } else if (currentStatus == 'DRIVER_ARRIVING') {
        displayStatus = 'Driver Is Arriving';
      } else if (currentStatus == 'STARTED') {
        displayStatus = 'Trip In Progress';
      } else if (currentStatus == 'CANCELLED') {
        displayStatus = 'Ride Cancelled';
      }

      final pickupLatitude = parseCoordinate(
        ride['pickup_latitude'],
      );

      final pickupLongitude = parseCoordinate(
        ride['pickup_longitude'],
      );

      LatLng? newPickupPosition;

      if (pickupLatitude != null &&
          pickupLongitude != null &&
          validCoordinates(
            pickupLatitude,
            pickupLongitude,
          )) {
        newPickupPosition = LatLng(
          pickupLatitude,
          pickupLongitude,
        );
      }

// --------------------------------------------------
// DESTINATION GPS COORDINATES
// --------------------------------------------------

final destinationLatitude = parseCoordinate(
  ride['destination_latitude'],
);

final destinationLongitude = parseCoordinate(
  ride['destination_longitude'],
);

LatLng? newDestinationPosition;

if (destinationLatitude != null &&
    destinationLongitude != null &&
    validCoordinates(
      destinationLatitude,
      destinationLongitude,
    )) {
  newDestinationPosition = LatLng(
    destinationLatitude,
    destinationLongitude,
  );
}

      final previousPickupPosition = pickupPosition;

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

        pickupPosition = newPickupPosition;
        destinationPosition = newDestinationPosition;
      });

      if (previousPickupPosition == null &&
          newPickupPosition != null &&
          driverPosition == null) {
        await showBothLocations();
      }

      if (currentStatus == 'CANCELLED') {
        refreshTimer?.cancel();
        markerAnimationController.stop();

        setState(() {
          routePoints = [];
          routeDistance = '-';
          routeDuration = '-';
        });

        return;
      }

      final driverId = ride['assigned_driver'];

      if (driverId == null) {
        markerAnimationController.stop();

        setState(() {
          driverPosition = null;
          animationStartPosition = null;
          animationEndPosition = null;

          driverLatitude = '-';
          driverLongitude = '-';

          routePoints = [];
          routeDistance = '-';
          routeDuration = '-';
          lastRouteUpdate = null;
        });

        return;
      }

      final int? parsedDriverId =
          driverId is int
              ? driverId
              : int.tryParse(driverId.toString());

      if (parsedDriverId == null) return;

      final Driver? driver =
          await driverService.getDriver(
        parsedDriverId,
      );

      if (!mounted || driver == null) return;

      final latitude = parseCoordinate(
        driver.currentLatitude,
      );

      final longitude = parseCoordinate(
        driver.currentLongitude,
      );

      if (latitude == null ||
          longitude == null ||
          !validCoordinates(latitude, longitude)) {
        return;
      }

      final newPosition = LatLng(
        latitude,
        longitude,
      );

      final wasDriverMissing =
          driverPosition == null;

      setState(() {
        driverLatitude = latitude.toString();
        driverLongitude = longitude.toString();
      });

      animateDriverMarker(newPosition);

      if (wasDriverMissing) {
        await showBothLocations();
      }

// --------------------------------------------------
// REFRESH ROUTE WHEN RIDE STATUS CHANGES
// --------------------------------------------------

if (loadedRouteStatus != currentStatus) {
  loadedRouteStatus = currentStatus;

  lastRouteUpdate = null;

  setState(() {
    routePoints = [];
    routeDistance = '-';
    routeDuration = '-';
    routeType = '';
  });
}

      await loadDriverRoute();
    } catch (e) {
      debugPrint('Ride tracking error: $e');
    } finally {
      isLoadingRide = false;
    }
  }

  // --------------------------------------------------
  // CALL DRIVER
  // --------------------------------------------------

  Future<void> callDriver() async {
    if (driverPhone == '-' ||
        driverPhone.isEmpty) {
      return;
    }

    final phoneUri = Uri(
      scheme: 'tel',
      path: driverPhone,
    );

    try {
      await launchUrl(phoneUri);
    } catch (e) {
      debugPrint('Call driver error: $e');
    }
  }

  // --------------------------------------------------
  // CANCEL RIDE
  // --------------------------------------------------

  Future<void> cancelRide() async {
    if (isCancelling) return;

    final shouldCancel = await showDialog<bool>(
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

    if (shouldCancel != true || !mounted) return;

    setState(() {
      isCancelling = true;
    });

    bool success = false;

    try {
      success = await RequestRideService.cancelRide(
        widget.rideId,
      );
    } catch (e) {
      debugPrint('Cancel ride error: $e');
    }

    if (!mounted) return;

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

  // --------------------------------------------------
  // BUILD MAP
  // --------------------------------------------------

  Widget buildDriverMap() {
    final driver = driverPosition;
    final pickup = pickupPosition;

    final initialPosition = pickup ?? driver;

    if (initialPosition == null) {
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
                'Waiting for pickup or driver location...',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final Set<Marker> markers = {};

    if (pickup != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('pickup'),
          position: pickup,
          infoWindow: const InfoWindow(
            title: 'Passenger Pickup',
            snippet: 'Confirmed Pickup Location',
          ),
          icon: pickupMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueGreen,
              ),
          anchor: const Offset(0.5, 1.0),
        ),
      );
    }

    if (driver != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: driver,
          infoWindow: InfoWindow(
            title: driverName,
            snippet: 'Driver Location',
          ),
          icon: driverMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueAzure,
              ),
          anchor: const Offset(0.5, 1.0),
        ),
      );
    }

// --------------------------------------------------
// RED DESTINATION MARKER
// --------------------------------------------------

if (rideStatus == 'STARTED' &&
    destinationPosition != null) {
  markers.add(
    Marker(
      markerId: const MarkerId('destination'),
      position: destinationPosition!,
      infoWindow: const InfoWindow(
        title: 'Trip Destination',
      ),
      icon: BitmapDescriptor.defaultMarkerWithHue(
        BitmapDescriptor.hueRed,
      ),
      anchor: const Offset(0.5, 1.0),
    ),
  );
}

    final Set<Polyline> polylines = {};

    if (routePoints.length >= 2) {
      polylines.add(
        Polyline(
          polylineId: PolylineId(
  routeType.isEmpty ? 'driver_route' : routeType,
),
          points: routePoints,
          color: Colors.blue,
          width: 5,
          geodesic: false,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Live Ride Tracking',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        const Text(
          '🟢 Green: Pickup     🔵 Blue: Driver',
        ),

        const SizedBox(height: 10),

        SizedBox(
          height: 300,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: initialPosition,
                zoom: 15,
              ),
              markers: markers,
              polylines: polylines,
              zoomControlsEnabled: true,
              mapType: MapType.normal,
              onMapCreated: (controller) {
                mapController = controller;

                WidgetsBinding.instance
                    .addPostFrameCallback((_) {
                  if (mounted) {
                    showBothLocations();
                  }
                });
              },
            ),
          ),
        ),

        const SizedBox(height: 10),

        OutlinedButton.icon(
  onPressed: routePoints.length >= 2
      ? showEntireRoute
      : showBothLocations,
  icon: const Icon(
    Icons.center_focus_strong,
  ),
  label: Text(
    routePoints.length >= 2
        ? 'SHOW ENTIRE ROUTE'
        : 'SHOW PICKUP & DRIVER',
  ),
),

        if (routePoints.isNotEmpty) ...[
          const SizedBox(height: 10),

          ListTile(
            leading: const Icon(
              Icons.route,
              color: Colors.blue,
            ),
            title: Text(
  routeType == 'DRIVER_TO_DESTINATION'
      ? 'Remaining Distance to Destination'
      : 'Driver to Pickup Distance',
),
            subtitle: Text(routeDistance),
          ),

          ListTile(
            leading: const Icon(
              Icons.access_time,
              color: Colors.blue,
            ),
            title: const Text(
              'Estimated Driving Time',
            ),
            subtitle: Text(routeDuration),
          ),
        ],
      ],
    );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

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

Text(
  'Ride ID: ${widget.rideId}',
  style: const TextStyle(
    fontSize: 14,
    color: Colors.blue,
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
                  leading: const Icon(
                    Icons.my_location,
                  ),
                  title: const Text('Pickup Location'),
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
                  leading: const Icon(
                    Icons.directions_car,
                  ),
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
                  leading: const Icon(
                    Icons.location_on,
                  ),
                  title: const Text('Driver Latitude'),
                  subtitle: Text(driverLatitude),
                ),

                ListTile(
                  leading: const Icon(
                    Icons.location_on,
                  ),
                  title: const Text('Driver Longitude'),
                  subtitle: Text(driverLongitude),
                ),

                const SizedBox(height: 15),

                ElevatedButton.icon(
                  onPressed: callDriver,
                  icon: const Icon(Icons.call),
                  label: const Text('CALL DRIVER'),
                ),

                const SizedBox(height: 10),

                if (canCancel)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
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
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}