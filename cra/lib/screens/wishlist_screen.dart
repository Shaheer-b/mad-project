import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/car_model.dart';
import '../services/firestore_service.dart';
import 'car_detail_screen.dart';

class WishlistScreen extends StatelessWidget {
  final String userId;

  const WishlistScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('My Wishlist')),
      body: StreamBuilder<List<CarModel>>(
        stream: firestore.streamWishlistCars(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            print('❌ [WishlistScreen] Error: ${snapshot.error}');
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading wishlist: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final cars = snapshot.data ?? [];
          if (cars.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Your wishlist is empty',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add cars to your wishlist to save them for later',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: cars.length,
            itemBuilder: (context, index) {
              final car = cars[index];
              return _WishlistCarCard(car: car, userId: userId);
            },
          );
        },
      ),
    );
  }
}

class _WishlistCarCard extends StatefulWidget {
  final CarModel car;
  final String userId;

  const _WishlistCarCard({required this.car, required this.userId});

  @override
  State<_WishlistCarCard> createState() => _WishlistCarCardState();
}

class _WishlistCarCardState extends State<_WishlistCarCard> {
  bool _isRemoving = false;

  Future<void> _removeFromWishlist() async {
    if (_isRemoving) return;

    setState(() => _isRemoving = true);
    try {
      final firestore = FirestoreService();
      await firestore.removeFromWishlist(widget.userId, widget.car.carId);

      // No need to reload user data - StreamBuilder will update automatically
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from wishlist'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('❌ [WishlistScreen] Error removing from wishlist: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRemoving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CarDetailScreen(carId: widget.car.carId),
            ),
          );
        },
        child: Row(
          children: [
            if (widget.car.images.isNotEmpty)
              SizedBox(
                width: 140,
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Image.memory(
                    base64Decode(widget.car.images.first),
                    fit: BoxFit.cover,
                  ),
                ),
              )
            else
              const SizedBox(
                width: 140,
                child: Icon(Icons.directions_car, size: 64),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.car.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      widget.car.vehicleType,
                      style: const TextStyle(color: Colors.grey),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.settings, size: 16),
                        const SizedBox(width: 4),
                        Text(widget.car.transmission),
                        const SizedBox(width: 12),
                        const Icon(Icons.local_gas_station, size: 16),
                        const SizedBox(width: 4),
                        Text(widget.car.fuelType),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          '\$${widget.car.pricePerDay.toStringAsFixed(0)}/day',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                        const Spacer(),
                        if (widget.car.isAvailable)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  size: 14,
                                  color: Colors.green,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Available',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.block, size: 14, color: Colors.red),
                                SizedBox(width: 4),
                                Text(
                                  'Booked',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: _isRemoving ? null : _removeFromWishlist,
              icon: _isRemoving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.favorite, color: Colors.red),
              tooltip: 'Remove from wishlist',
            ),
          ],
        ),
      ),
    );
  }
}
