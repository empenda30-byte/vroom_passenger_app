import 'package:flutter/material.dart';

import '../services/driver_rating_service.dart';
import '../services/session_service.dart';

import 'home_screen.dart';

class TripCompletedScreen extends StatefulWidget {
  final String driverName;
  final String vehicleType;
  final String distanceKm;
  final String fare;
  final int tripId;

  const TripCompletedScreen({
    super.key,
    required this.driverName,
    required this.vehicleType,
    required this.distanceKm,
    required this.fare,
    required this.tripId,
  });

  @override
  State<TripCompletedScreen> createState() =>
      _TripCompletedScreenState();
}

class _TripCompletedScreenState
    extends State<TripCompletedScreen> {

  int selectedRating = 5;

  final TextEditingController commentController =
      TextEditingController();

  bool isSubmitting = false;
  bool ratingSubmitted = false;

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  Future<void> submitRating() async {

    if (isSubmitting || ratingSubmitted) {
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    final success =
        await DriverRatingService.submitRating(
      driverName: widget.driverName,
      passengerName:
          SessionService.passengerName ?? '',
      tripId: widget.tripId,
      rating: selectedRating,
      comment: commentController.text.trim(),
    );

    if (!mounted) return;

    setState(() {
      isSubmitting = false;

      if (success) {
        ratingSubmitted = true;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Rating and review submitted successfully'
              : 'Failed to submit rating. Please try again.',
        ),
      ),
    );
  }

  void goHome() {

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const HomeScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Trip Completed',
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              mainAxisSize: MainAxisSize.min,

              children: [

                const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 100,
                ),

                const SizedBox(height: 20),

                const Text(
                  'Thank You For Riding With Vroom',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 30),

                ListTile(
                  leading: const Icon(
                    Icons.person,
                  ),
                  title: const Text('Driver'),
                  subtitle: Text(
                    widget.driverName,
                  ),
                ),

                ListTile(
                  leading: const Icon(
                    Icons.directions_car,
                  ),
                  title: const Text('Vehicle'),
                  subtitle: Text(
                    widget.vehicleType,
                  ),
                ),

                ListTile(
                  leading: const Icon(
                    Icons.route,
                  ),
                  title: const Text('Distance'),
                  subtitle: Text(
                    '${widget.distanceKm} km',
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Rate Your Driver',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.center,

                  children: List.generate(
                    5,

                    (index) => IconButton(
                      icon: Icon(
                        index < selectedRating
                            ? Icons.star
                            : Icons.star_border,

                        color: Colors.amber,
                        size: 35,
                      ),

                      onPressed: ratingSubmitted ||
                              isSubmitting
                          ? null
                          : () {
                              setState(() {
                                selectedRating =
                                    index + 1;
                              });
                            },
                    ),
                  ),
                ),

                Text(
                  '$selectedRating Star(s)',
                ),

                const SizedBox(height: 25),

                const Text(
                  'Write a Review (Optional)',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: commentController,

                  enabled: !ratingSubmitted &&
                      !isSubmitting,

                  maxLines: 4,
                  maxLength: 500,

                  decoration: InputDecoration(
                    hintText:
                        'Tell us about your experience with this driver...',

                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                    ),

                    prefixIcon: const Icon(
                      Icons.rate_review,
                      color: Colors.amber,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,

                  child: ElevatedButton.icon(
                    onPressed: isSubmitting ||
                            ratingSubmitted
                        ? null
                        : submitRating,

                    icon: Icon(
                      ratingSubmitted
                          ? Icons.check_circle
                          : Icons.send,
                    ),

                    label: Text(
                      ratingSubmitted
                          ? 'RATING SUBMITTED'
                          : isSubmitting
                              ? 'SUBMITTING...'
                              : 'SUBMIT RATING & REVIEW',
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                ElevatedButton.icon(
                  onPressed: goHome,

                  icon: const Icon(
                    Icons.home,
                  ),

                  label: const Text(
                    'Back To Home',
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