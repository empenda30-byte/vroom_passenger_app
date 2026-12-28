import 'package:flutter/material.dart';

import '../services/trip_history_service.dart';
import '../services/ride_tracking_service.dart';
import '../services/session_service.dart';

import 'ride_tracking_screen.dart';
import 'trip_completed_screen.dart';

class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key});

  @override
  State<TripHistoryScreen> createState() =>
      _TripHistoryScreenState();
}

class _TripHistoryScreenState
    extends State<TripHistoryScreen> {

  final TripHistoryService historyService =
      TripHistoryService();

  final RideTrackingService trackingService =
      RideTrackingService();

  List<Map<String, dynamic>> trips = [];

  Map<String, dynamic>? activeRide;

  bool isLoading = true;

  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadTrips();
  }

  // --------------------------------------------------
  // LOAD TRIPS
  // --------------------------------------------------

  Future<void> loadTrips() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final results = await Future.wait<dynamic>([
        historyService.getTrips(),
        trackingService.getActiveRide(),
      ]);

      final historyData =
          results[0] as List<dynamic>;

      final currentRide =
          results[1] as Map<String, dynamic>?;

      final passengerName =
          (SessionService.passengerName ?? '')
              .trim()
              .toLowerCase();

      final filteredTrips = historyData
          .whereType<Map<String, dynamic>>()
          .where((trip) {
        final tripPassenger =
            (trip['user_name'] ?? '')
                .toString()
                .trim()
                .toLowerCase();

        return tripPassenger == passengerName;
      }).toList();

      filteredTrips.sort((a, b) {
        final aId =
            int.tryParse(a['id'].toString()) ?? 0;

        final bId =
            int.tryParse(b['id'].toString()) ?? 0;

        return bId.compareTo(aId);
      });

      if (!mounted) return;

      setState(() {
        trips = filteredTrips;
        activeRide = currentRide;
        isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'Trip history loading error: $e',
      );

      if (!mounted) return;

      setState(() {
        errorMessage =
            'Unable to load trips. Please try again.';

        isLoading = false;
      });
    }
  }

  // --------------------------------------------------
  // OPEN ACTIVE RIDE
  // --------------------------------------------------

  Future<void> openActiveRide() async {
    final ride = activeRide;

    if (ride == null) return;

    final rideId = int.tryParse(
      ride['id'].toString(),
    );

    if (rideId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid ride ID.'),
        ),
      );

      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RideTrackingScreen(
          rideId: rideId,
        ),
      ),
    );

    if (mounted) {
      loadTrips();
    }
  }

  // --------------------------------------------------
  // OPEN COMPLETED TRIP RATING SCREEN
  // --------------------------------------------------

  Future<void> openRatingScreen(
    Map<String, dynamic> trip,
  ) async {

    // trip_id identifies the original ride.
    // Do not substitute the trip-history record ID.

    final rideId = int.tryParse(
      (trip['trip_id'] ?? '').toString(),
    );

    if (rideId == null || rideId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This trip does not have a valid ride ID.',
          ),
        ),
      );

      return;
    }

    final driverName =
        (trip['driver_name'] ?? '-').toString();

    final vehicleType =
        (trip['vehicle_type'] ?? '-').toString();

    final distanceKm =
        (trip['distance_km'] ?? '-').toString();

    final fare =
        (trip['fare'] ?? '-').toString();

    debugPrint(
      'Opening rating screen for Ride ID: $rideId',
    );

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TripCompletedScreen(
          driverName: driverName,
          vehicleType: vehicleType,
          distanceKm: distanceKm,
          fare: fare,
          tripId: rideId,
        ),
      ),
    );

    if (mounted) {
      loadTrips();
    }
  }

  // --------------------------------------------------
  // CURRENT RIDE CARD
  // --------------------------------------------------

  Widget buildActiveRideCard() {
    final ride = activeRide;

    if (ride == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No active ride found.',
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              'Ride ID: ${ride['id']}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Status: ${ride['status'] ?? '-'}',
            ),

            Text(
              'Pickup: ${ride['pickup_location'] ?? '-'}',
            ),

            Text(
              'Destination: ${ride['destination'] ?? '-'}',
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: openActiveRide,
              icon: const Icon(
                Icons.location_on,
              ),
              label: const Text(
                'TRACK RIDE',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // COMPLETED TRIP CARD
  // --------------------------------------------------

  Widget buildCompletedTripCard(
    Map<String, dynamic> trip,
  ) {

    final tripStatus =
        (trip['status'] ?? '')
            .toString()
            .trim()
            .toUpperCase();

    final rideId = int.tryParse(
      (trip['trip_id'] ?? '').toString(),
    );

    final canRate =
        tripStatus == 'COMPLETED' &&
        rideId != null &&
        rideId > 0;

    return Card(
      margin: const EdgeInsets.symmetric(
        vertical: 6,
      ),

      child: Padding(
        padding: const EdgeInsets.all(12),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            ListTile(
              leading: const Icon(
                Icons.local_taxi,
                color: Colors.blue,
              ),

              title: Text(
                (trip['driver_name'] ??
                        'Unknown Driver')
                    .toString(),
              ),

              subtitle: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    '${trip['pickup_location'] ?? '-'} → '
                    '${trip['destination'] ?? '-'}',
                  ),

                  Text(
                    'Vehicle: ${trip['vehicle_type'] ?? '-'}',
                  ),

                  Text(
                    'Fare: TZS ${trip['fare'] ?? '-'}',
                  ),

                  Text(
                    'Status: ${trip['status'] ?? '-'}',
                  ),

                  Text(
                    'Date: ${trip['date'] ?? '-'}',
                  ),

                  if (rideId != null)
                    Text(
                      'Ride ID: $rideId',
                    ),
                ],
              ),
            ),

            if (canRate) ...[
              const SizedBox(height: 8),

              Padding(
                padding: const EdgeInsets.only(
                  left: 16,
                ),

                child: OutlinedButton.icon(
                  onPressed: () {
                    openRatingScreen(trip);
                  },

                  icon: const Icon(
                    Icons.star,
                    color: Colors.amber,
                  ),

                  label: const Text(
                    'RATE DRIVER',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Trips',
        ),

        actions: [
          IconButton(
            onPressed:
                isLoading ? null : loadTrips,

            icon: const Icon(
              Icons.refresh,
            ),

            tooltip: 'Refresh trips',
          ),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: loadTrips,

              child: ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),

                padding: const EdgeInsets.all(16),

                children: [
                  const Text(
                    'Current Ride',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  buildActiveRideCard(),

                  const SizedBox(height: 24),

                  const Text(
                    'Trip History',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.all(12),

                      child: Text(
                        errorMessage!,
                      ),
                    ),

                  if (trips.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),

                      child: Text(
                        'No completed trips found.',
                      ),
                    ),

                  ...trips.map(
                    buildCompletedTripCard,
                  ),
                ],
              ),
            ),
    );
  }
}