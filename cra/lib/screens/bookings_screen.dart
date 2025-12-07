import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../bloc/booking/booking_cubit.dart';
import '../models/booking_model.dart';
import '../services/firestore_service.dart';
import '../utils/location_utils.dart';
import 'review_submission_screen.dart';

class BookingsScreen extends StatefulWidget {
  final String userId;
  final String? highlightBookingId;

  const BookingsScreen({
    super.key,
    required this.userId,
    this.highlightBookingId,
  });

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _hasScrolled = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBooking(int index, int itemCount) {
    if (_hasScrolled || index < 0) return;
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && !_hasScrolled) {
        // Calculate scroll position: padding + (item height + separator) * index
        const padding = 12.0;
        const itemHeight = 200.0; // Approximate height of each card
        const separatorHeight = 8.0;
        final scrollPosition = padding + (itemHeight + separatorHeight) * index;
        
        _scrollController.animateTo(
          scrollPosition.clamp(0.0, _scrollController.position.maxScrollExtent),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
        _hasScrolled = true;
        print('✅ [BookingsScreen] Scrolled to booking at index $index');
      }
    });
  }

  Future<void> _openInGoogleMaps(BuildContext context, String location) async {
    try {
      print('🔄 [BookingsScreen] Opening location in Google Maps: $location');
      LatLng? coordinates;
      
      // Try to parse coordinates from location string
      if (LocationUtils.hasCoordinates(location)) {
        coordinates = LocationUtils.parseCoordinates(location);
      } else {
        // If it's an address, try to geocode it
        // For now, we'll use the address directly in the URL
        final encodedAddress = Uri.encodeComponent(location);
        final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$encodedAddress');
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
          print('✅ [BookingsScreen] Opened Google Maps with address');
          return;
        } else {
          throw Exception('Could not launch Google Maps');
        }
      }
      
      if (coordinates != null) {
        // Open Google Maps with coordinates
        final url = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=${coordinates.latitude},${coordinates.longitude}',
        );
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
          print('✅ [BookingsScreen] Opened Google Maps with coordinates');
        } else {
          throw Exception('Could not launch Google Maps');
        }
      }
    } catch (e, stackTrace) {
      print('❌ [BookingsScreen] Error opening Google Maps: $e');
      print('📍 Stack trace: $stackTrace');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to open Google Maps: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingCubit = context.read<BookingCubit>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
      ),
      body: StreamBuilder<List<BookingModel>>(
        stream: bookingCubit.streamUserBookings(widget.userId),
        builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                // Error is already logged in FirestoreService
                print('❌ [BookingsScreen] Stream error: ${snapshot.error}');
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      const Text(
                        'Error loading bookings. Check terminal for details.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${snapshot.error}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }
        final bookings = snapshot.data ?? [];
        if (bookings.isEmpty) {
          return const Center(
            child: Text('You have no bookings yet.'),
          );
        }

        // Find index of booking to highlight if provided
        final highlightBookingId = widget.highlightBookingId;
        int? highlightIndex;
        if (highlightBookingId != null) {
          highlightIndex = bookings.indexWhere(
            (b) => b.bookingId == highlightBookingId,
          );
          if (highlightIndex >= 0) {
            print('📍 [BookingsScreen] Found booking at index $highlightIndex');
            _scrollToBooking(highlightIndex, bookings.length);
          } else {
            print('⚠️ [BookingsScreen] Booking not found: $highlightBookingId');
          }
        }

        return ListView.separated(
          controller: _scrollController,
          padding: const EdgeInsets.all(12),
          itemCount: bookings.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final b = bookings[index];
            final isHighlighted = b.bookingId == highlightBookingId;
            Color statusColor;
            switch (b.bookingStatus.toLowerCase()) {
              case 'confirmed':
                statusColor = Colors.green;
                break;
              case 'cancelled':
                statusColor = Colors.red;
                break;
              case 'completed':
                statusColor = Colors.blue;
                break;
              default:
                statusColor = Colors.orange;
            }

            return Card(
              elevation: isHighlighted ? 4 : 1,
              color: isHighlighted ? Colors.blue.shade50 : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: isHighlighted
                    ? const BorderSide(color: Colors.blue, width: 2)
                    : BorderSide.none,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Booking #${b.bookingId.substring(0, 8)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${DateFormat.yMMMd().format(b.pickupDate)} - ${DateFormat.yMMMd().format(b.dropoffDate)}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '\$${b.totalAmount.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                b.bookingStatus.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    // Show location and Google Maps button for confirmed bookings
                    if (b.bookingStatus.toLowerCase() == 'confirmed') ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.withOpacity(0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.check_circle, color: Colors.green, size: 20),
                                const SizedBox(width: 8),
                                const Text(
                                  'Booking Confirmed',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (b.pickupLocation.isNotEmpty) ...[
                              Row(
                                children: [
                                  const Icon(Icons.location_on, color: Colors.red, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      b.pickupLocation,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: () => _openInGoogleMaps(context, b.pickupLocation),
                                  icon: const Icon(Icons.map, size: 20),
                                  label: const Text(
                                    'Open in Google Maps',
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                ),
                              ),
                            ] else ...[
                              Row(
                                children: [
                                  const Icon(Icons.info_outline, color: Colors.orange, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Location not available. Please contact support.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.orange[800],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    // Write Review button for completed bookings
                    if (b.bookingStatus.toLowerCase() == 'completed') ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            // Fetch car details
                            try {
                              final firestore = FirestoreService();
                              final car = await firestore.getCarById(b.carId);
                              if (car != null && mounted) {
                                final result = await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ReviewSubmissionScreen(
                                      booking: b,
                                      car: car,
                                    ),
                                  ),
                                );
                                if (result == true && mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Review submitted successfully!'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              } else if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Car not found'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            } catch (e) {
                              print('❌ [BookingsScreen] Error opening review screen: $e');
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.rate_review),
                          label: const Text('Write a Review'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
        },
      ),
    );
  }
}
