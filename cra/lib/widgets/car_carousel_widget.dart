import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/car/car_cubit.dart';
import '../models/car_model.dart';
import '../screens/car_detail_screen.dart';

class CarCarouselWidget extends StatefulWidget {
  const CarCarouselWidget({super.key});

  @override
  State<CarCarouselWidget> createState() => _CarCarouselWidgetState();
}

class _CarCarouselWidgetState extends State<CarCarouselWidget> {
  late PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;
  int _lastItemCount = 0;
  bool _isUserScrolling = false;
  bool _timerStarted = false;
  bool _callbackScheduled = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.9);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoScroll(int itemCount) {
    // Don't auto-scroll if only one item or no items
    if (itemCount <= 1) {
      _timer?.cancel();
      _timerStarted = false;
      _lastItemCount = itemCount;
      return;
    }

    // Only start timer once or if item count changed
    if (_timerStarted && _lastItemCount == itemCount) {
      return; // Timer already running for this item count
    }

    // Cancel existing timer
    _timer?.cancel();

    // Update item count and mark timer as started
    _lastItemCount = itemCount;
    _timerStarted = true;

    // Start new timer (2.5 seconds for faster scrolling)
    _timer = Timer.periodic(const Duration(milliseconds: 1000), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // Don't auto-scroll if user is manually scrolling
      if (_isUserScrolling) {
        return;
      }

      if (_pageController.hasClients) {
        // Get current page from controller instead of state
        final currentPage = _pageController.page?.round() ?? _currentPage;
        final nextPage = currentPage < itemCount - 1
            ? currentPage + 1
            : 0; // Loop back to first page

        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 400), // Faster animation
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final carCubit = context.read<CarCubit>();

    return StreamBuilder<List<CarModel>>(
      stream: carCubit.streamCars(availableOnly: true),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 220,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || snapshot.data == null) {
          return const SizedBox.shrink();
        }

        final cars = snapshot.data!;
        if (cars.isEmpty) {
          return const SizedBox.shrink();
        }

        // Take maximum 5 cars
        final featuredCars = cars.take(5).toList();

        // Start auto-scroll after first frame (only if item count changed or timer not started)
        if ((_lastItemCount != featuredCars.length || !_timerStarted) &&
            !_callbackScheduled) {
          _callbackScheduled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              // Wait a bit to ensure PageView is fully built
              Future.delayed(const Duration(milliseconds: 1000), () {
                if (mounted && _pageController.hasClients) {
                  _startAutoScroll(featuredCars.length);
                  _callbackScheduled = false; // Reset flag after starting
                }
              });
            }
          });
        }

        return Container(
          height: 220,
          margin: const EdgeInsets.symmetric(vertical: 12),
          child: PageView.builder(
            key: const ValueKey(
              'car_carousel',
            ), // Preserve state across rebuilds
            itemCount: featuredCars.length,
            controller: _pageController,
            onPageChanged: (index) {
              // Update current page without setState to avoid rebuilds
              _currentPage = index;
              // Reset user scrolling flag after a delay
              _isUserScrolling = true;
              Future.delayed(const Duration(seconds: 2), () {
                if (mounted) {
                  _isUserScrolling = false;
                }
              });
            },
            itemBuilder: (context, index) {
              final car = featuredCars[index];
              return GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CarDetailScreen(carId: car.carId),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Car Image
                        if (car.images.isNotEmpty)
                          Image.memory(
                            base64Decode(car.images.first),
                            fit: BoxFit.cover,
                          )
                        else
                          Container(
                            color: Colors.grey[300],
                            child: const Icon(
                              Icons.directions_car,
                              size: 64,
                              color: Colors.grey,
                            ),
                          ),
                        // Gradient overlay
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.7),
                              ],
                            ),
                          ),
                        ),
                        // Car info at bottom
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  car.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      '\$${car.pricePerDay.toStringAsFixed(0)}/day',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        'Available',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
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
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
