import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../bloc/auth/auth_cubit.dart';
import '../models/car_model.dart';
import '../models/comparison_model.dart';
import '../services/firestore_service.dart';

class CarComparisonScreen extends StatefulWidget {
  final List<String> carIds;
  final ComparisonModel? savedComparison;

  const CarComparisonScreen({
    super.key,
    required this.carIds,
    this.savedComparison,
  });

  @override
  State<CarComparisonScreen> createState() => _CarComparisonScreenState();
}

class _CarComparisonScreenState extends State<CarComparisonScreen> {
  final FirestoreService _firestore = FirestoreService();
  List<CarModel?> _cars = [];
  bool _loading = true;
  bool _saving = false;
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.savedComparison?.name != null) {
      _nameController.text = widget.savedComparison!.name!;
    }
    _loadCars();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadCars() async {
    setState(() => _loading = true);
    try {
      final cars = await Future.wait(
        widget.carIds.map((id) => _firestore.getCarById(id)),
      );
      setState(() {
        _cars = cars;
        _loading = false;
      });
    } catch (e) {
      print('❌ [CarComparisonScreen] Error loading cars: $e');
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading cars: $e')));
      }
    }
  }

  Future<void> _saveComparison() async {
    final authCubit = context.read<AuthCubit>();
    final user = authCubit.currentUser;
    final userId = widget.savedComparison?.userId ?? user?.uid;

    if (userId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('User not found')));
      return;
    }

    setState(() => _saving = true);
    try {
      final comparison =
          (widget.savedComparison ??
                  ComparisonModel(
                    comparisonId: '',
                    userId: userId,
                    carIds: widget.carIds,
                    createdAt: DateTime.now(),
                  ))
              .copyWith(
                carIds: widget.carIds,
                name: _nameController.text.trim().isEmpty
                    ? null
                    : _nameController.text.trim(),
                updatedAt: DateTime.now(),
              );

      await _firestore.saveComparison(comparison);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Comparison saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ [CarComparisonScreen] Error saving comparison: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _shareComparison() async {
    if (_cars.isEmpty || _cars.any((c) => c == null)) return;

    final buffer = StringBuffer();
    buffer.writeln('🚗 Car Comparison\n');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    for (var car in _cars) {
      if (car == null) continue;
      buffer.writeln('${car.name}');
      buffer.writeln('${car.vehicleType} • ${car.year}');
      buffer.writeln('Price: \$${car.pricePerDay.toStringAsFixed(0)}/day');
      buffer.writeln(
        'Rating: ${car.rating.toStringAsFixed(1)} ⭐ (${car.reviewCount} reviews)',
      );
      buffer.writeln('Transmission: ${car.transmission}');
      buffer.writeln('Fuel: ${car.fuelType}');
      buffer.writeln('Seats: ${car.seats}');
      if (car.horsepower != null)
        buffer.writeln('Horsepower: ${car.horsepower!.toStringAsFixed(0)} HP');
      if (car.fuelConsumption != null)
        buffer.writeln(
          'Fuel Consumption: ${car.fuelConsumption!.toStringAsFixed(1)} km/L',
        );
      buffer.writeln(
        '\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n',
      );
    }

    await Share.share(buffer.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare Cars'),
        actions: [
          if (widget.savedComparison != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Comparison'),
                    content: const Text(
                      'Are you sure you want to delete this comparison?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  try {
                    await _firestore.deleteComparison(
                      widget.savedComparison!.comparisonId,
                    );
                    if (mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Comparison deleted'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  }
                }
              },
            ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareComparison,
            tooltip: 'Share comparison',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _cars.isEmpty || _cars.any((c) => c == null)
          ? const Center(child: Text('Error loading cars'))
          : Column(
              children: [
                // Save comparison section
                if (widget.savedComparison != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Comparison Name',
                              hintText: 'e.g., Sedan Comparison',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _saving ? null : _saveComparison,
                          icon: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Icon(Icons.save, size: 18),
                          label: const Text('Save'),
                        ),
                      ],
                    ),
                  ),
                // Comparison table
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: _ComparisonTable(cars: _cars.cast<CarModel>()),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  final List<CarModel> cars;

  const _ComparisonTable({required this.cars});

  @override
  Widget build(BuildContext context) {
    if (cars.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Table(
        columnWidths: {
          0: const FixedColumnWidth(150),
          for (int i = 1; i <= cars.length; i++) i: const FixedColumnWidth(200),
        },
        border: TableBorder.all(color: Colors.grey.shade300),
        children: [
          // Header row with car images and names
          TableRow(
            decoration: BoxDecoration(color: Colors.blue.shade50),
            children: [
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Specification',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ...cars.map(
                (car) => Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      if (car.images.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(car.images.first),
                            width: 120,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 120,
                                height: 80,
                                color: Colors.grey.shade300,
                                child: const Icon(Icons.directions_car),
                              );
                            },
                          ),
                        )
                      else
                        Container(
                          width: 120,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.directions_car),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        car.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        '${car.vehicleType} • ${car.year}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Price
          _buildRow(
            'Price/Day',
            cars.map((c) => '\$${c.pricePerDay.toStringAsFixed(0)}').toList(),
          ),
          // Rating
          _buildRow(
            'Rating',
            cars.map((c) {
              if (c.reviewCount == 0) return 'No reviews';
              return '${c.rating.toStringAsFixed(1)} ⭐ (${c.reviewCount})';
            }).toList(),
          ),
          // Transmission
          _buildRow('Transmission', cars.map((c) => c.transmission).toList()),
          // Fuel Type
          _buildRow('Fuel Type', cars.map((c) => c.fuelType).toList()),
          // Seats
          _buildRow('Seats', cars.map((c) => '${c.seats}').toList()),
          // Horsepower
          _buildRow(
            'Horsepower',
            cars
                .map(
                  (c) => c.horsepower != null
                      ? '${c.horsepower!.toStringAsFixed(0)} HP'
                      : 'N/A',
                )
                .toList(),
          ),
          // Fuel Consumption
          _buildRow(
            'Fuel Consumption',
            cars
                .map(
                  (c) => c.fuelConsumption != null
                      ? '${c.fuelConsumption!.toStringAsFixed(1)} km/L'
                      : 'N/A',
                )
                .toList(),
          ),
          // Engine Size
          _buildRow(
            'Engine Size',
            cars
                .map(
                  (c) => c.engineSize != null
                      ? '${c.engineSize!.toStringAsFixed(1)}L'
                      : 'N/A',
                )
                .toList(),
          ),
          // Mileage
          _buildRow(
            'Mileage',
            cars
                .map(
                  (c) => c.mileage != null
                      ? '${c.mileage!.toStringAsFixed(0)} km'
                      : 'N/A',
                )
                .toList(),
          ),
          // Color
          _buildRow('Color', cars.map((c) => c.color ?? 'N/A').toList()),
          // Body Type
          _buildRow('Body Type', cars.map((c) => c.bodyType ?? 'N/A').toList()),
          // Doors
          _buildRow(
            'Doors',
            cars.map((c) => c.doors != null ? '${c.doors}' : 'N/A').toList(),
          ),
          // Drive Type
          _buildRow(
            'Drive Type',
            cars.map((c) => c.driveType ?? 'N/A').toList(),
          ),
          // Features
          _buildRow(
            'Features',
            cars
                .map((c) => c.features.isEmpty ? 'None' : c.features.join(', '))
                .toList(),
          ),
          // Availability
          _buildRow(
            'Availability',
            cars
                .map((c) => c.isAvailable ? '✅ Available' : '❌ Booked')
                .toList(),
          ),
        ],
      ),
    );
  }

  TableRow _buildRow(String label, List<String> values) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        ...values.map(
          (value) => Padding(
            padding: const EdgeInsets.all(8),
            child: Text(value, style: const TextStyle(fontSize: 13)),
          ),
        ),
      ],
    );
  }
}
