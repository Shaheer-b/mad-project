import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth/auth_cubit.dart';
import '../bloc/car/car_cubit.dart';
import '../models/car_model.dart';
import '../services/firestore_service.dart';
import 'car_detail_screen.dart';

class CarListScreen extends StatefulWidget {
  const CarListScreen({super.key});

  @override
  State<CarListScreen> createState() => _CarListScreenState();
}

class _CarListScreenState extends State<CarListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _availableOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final carCubit = context.read<CarCubit>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search by name or brand',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  FilterChip(
                    label: const Text('Available only'),
                    selected: _availableOnly,
                    onSelected: (selected) {
                      setState(() => _availableOnly = selected);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<CarModel>>(
            stream: carCubit.streamCars(
              searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
              availableOnly: _availableOnly,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                // Error is already logged in FirestoreService
                print('❌ [CarListScreen] Stream error: ${snapshot.error}');
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      const Text(
                        'Error loading cars. Check terminal for details.',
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
              final cars = snapshot.data ?? [];
              if (cars.isEmpty) {
                return const Center(
                  child: Text('No cars available yet.'),
                );
              }

              return GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 1,
                  childAspectRatio: 2.8, // Reduced from 3 to accommodate rating
                  mainAxisSpacing: 12,
                ),
                itemCount: cars.length,
                itemBuilder: (context, index) {
                  final car = cars[index];
                  return _CarCard(car: car);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CarCard extends StatefulWidget {
  final CarModel car;

  const _CarCard({required this.car});

  @override
  State<_CarCard> createState() => _CarCardState();
}

class _CarCardState extends State<_CarCard> {

  @override
  Widget build(BuildContext context) {
    final authCubit = context.read<AuthCubit>();
    final authState = authCubit.state;
    final isAdmin = authState is AuthAuthenticated && authState.isAdmin;

    return GestureDetector(
      onTap: widget.car.isAvailable
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CarDetailScreen(carId: widget.car.carId),
                ),
              );
            }
          : null, // Disable tap if car is not available
      child: Opacity(
        opacity: widget.car.isAvailable ? 1.0 : 0.6, // Make it visually disabled
        child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Row(
              children: [
                if (widget.car.images.isNotEmpty)
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Image.memory(
                      base64Decode(widget.car.images.first),
                      fit: BoxFit.cover,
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
                  mainAxisSize: MainAxisSize.min,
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
                        Flexible(
                          child: Text(
                            widget.car.transmission,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.local_gas_station, size: 16),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            widget.car.fuelType,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    // Rating display (compact)
                    if (widget.car.reviewCount > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star,
                            size: 14,
                            color: Colors.amber,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            widget.car.rating.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${widget.car.reviewCount})',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '\$${widget.car.pricePerDay.toStringAsFixed(0)}/day',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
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
                                Icon(Icons.check_circle, size: 14, color: Colors.green),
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
          ],
            ),
            // Wishlist button (only for non-admin users)
            if (!isAdmin && authState is AuthAuthenticated)
              Positioned(
                top: 8,
                right: 8,
                child: _WishlistButton(
                  carId: widget.car.carId,
                  userId: authState.user.userId,
                ),
              ),
          ],
        ),
        ),
      ),
    );
  }
}

// Reactive wishlist button widget for car cards
class _WishlistButton extends StatefulWidget {
  final String carId;
  final String userId;

  const _WishlistButton({
    required this.carId,
    required this.userId,
  });

  @override
  State<_WishlistButton> createState() => _WishlistButtonState();
}

class _WishlistButtonState extends State<_WishlistButton> {
  bool _isLoading = false;

  Future<void> _toggleWishlist(bool isInWishlist) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    try {
      final firestore = FirestoreService();
      if (isInWishlist) {
        await firestore.removeFromWishlist(widget.userId, widget.carId);
      } else {
        await firestore.addToWishlist(widget.userId, widget.carId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isInWishlist ? 'Removed from wishlist' : 'Added to wishlist',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('❌ [_WishlistButton] Error toggling wishlist: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return StreamBuilder<bool>(
      stream: firestore.isInWishlistStream(widget.userId, widget.carId),
      builder: (context, snapshot) {
        final isInWishlist = snapshot.data ?? false;

        return IconButton(
          onPressed: _isLoading
              ? null
              : () => _toggleWishlist(isInWishlist),
          icon: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                )
              : Icon(
                  isInWishlist ? Icons.favorite : Icons.favorite_border,
                  color: isInWishlist ? Colors.red : Colors.white,
                ),
          style: IconButton.styleFrom(
            backgroundColor: Colors.black.withOpacity(0.5),
            padding: const EdgeInsets.all(8),
          ),
          tooltip: isInWishlist
              ? 'Remove from wishlist'
              : 'Add to wishlist',
        );
      },
    );
  }
}
