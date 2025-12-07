import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../bloc/booking/booking_cubit.dart';
import '../../models/booking_model.dart';

class AdminBookingsScreen extends StatefulWidget {
  final String? highlightBookingId;
  
  const AdminBookingsScreen({super.key, this.highlightBookingId});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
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
        const itemHeight = 120.0;
        const separatorHeight = 8.0;
        final scrollPosition = padding + (itemHeight + separatorHeight) * index;
        
        _scrollController.animateTo(
          scrollPosition.clamp(0.0, _scrollController.position.maxScrollExtent),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
        _hasScrolled = true;
        print('✅ [AdminBookingsScreen] Scrolled to booking at index $index');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bookingCubit = context.read<BookingCubit>();
    final highlightBookingId = widget.highlightBookingId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Bookings'),
      ),
      body: StreamBuilder<List<BookingModel>>(
        stream: bookingCubit.streamAllBookings(),
        builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                // Error is already logged in FirestoreService
                print('❌ [AdminBookingsScreen] Stream error: ${snapshot.error}');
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
            child: Text('No bookings yet.'),
          );
        }

        // Find index of booking to highlight if provided
        int? highlightIndex;
        if (highlightBookingId != null) {
          highlightIndex = bookings.indexWhere(
            (b) => b.bookingId == highlightBookingId,
          );
          if (highlightIndex >= 0) {
            print('📍 [AdminBookingsScreen] Found booking at index $highlightIndex');
            _scrollToBooking(highlightIndex, bookings.length);
          } else {
            print('⚠️ [AdminBookingsScreen] Booking not found: $highlightBookingId');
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
              elevation: isHighlighted ? 4 : 2,
              color: isHighlighted ? Colors.blue.shade50 : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: isHighlighted
                    ? BorderSide(color: Colors.blue, width: 2)
                    : BorderSide.none,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Booking #${b.bookingId.substring(0, 8)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'User: ${b.userId.substring(0, 8)}...',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${DateFormat.yMMMd().format(b.pickupDate)} - ${DateFormat.yMMMd().format(b.dropoffDate)}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '\$${b.totalAmount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                          const SizedBox(height: 8),
                          PopupMenuButton<String>(
                          onSelected: (value) async {
                            await bookingCubit.updateBookingStatus(b.bookingId, value);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'pending',
                              child: Text('Pending'),
                            ),
                            PopupMenuItem(
                              value: 'confirmed',
                              child: Text('Confirmed'),
                            ),
                            PopupMenuItem(
                              value: 'cancelled',
                              child: Text('Cancelled'),
                            ),
                            PopupMenuItem(
                              value: 'completed',
                              child: Text('Completed'),
                            ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: statusColor.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  b.bookingStatus.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_drop_down,
                                  size: 16,
                                  color: statusColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    ),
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
