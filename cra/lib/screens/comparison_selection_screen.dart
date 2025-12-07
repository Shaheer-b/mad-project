import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/car_model.dart';
import '../services/firestore_service.dart';
import 'car_comparison_screen.dart';

class ComparisonSelectionScreen extends StatefulWidget {
  const ComparisonSelectionScreen({super.key});

  @override
  State<ComparisonSelectionScreen> createState() => _ComparisonSelectionScreenState();
}

class _ComparisonSelectionScreenState extends State<ComparisonSelectionScreen> {
  final FirestoreService _firestore = FirestoreService();
  final Set<String> _selectedCarIds = {};
  final int _maxSelection = 3;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Cars to Compare'),
        actions: [
          if (_selectedCarIds.length >= 2)
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CarComparisonScreen(
                      carIds: _selectedCarIds.toList(),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.compare_arrows),
              label: Text('Compare (${_selectedCarIds.length})'),
            ),
        ],
      ),
      body: StreamBuilder<List<CarModel>>(
        stream: _firestore.streamCars(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            );
          }

          final cars = snapshot.data ?? [];

          if (cars.isEmpty) {
            return const Center(child: Text('No cars available'));
          }

          return Column(
            children: [
              // Selection info
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.blue.shade50,
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedCarIds.isEmpty
                            ? 'Select 2-3 cars to compare'
                            : '${_selectedCarIds.length}/$_maxSelection cars selected',
                        style: TextStyle(
                          color: Colors.blue.shade900,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (_selectedCarIds.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          setState(() => _selectedCarIds.clear());
                        },
                        child: const Text('Clear'),
                      ),
                  ],
                ),
              ),
              // Car list
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: cars.length,
                  itemBuilder: (context, index) {
                    final car = cars[index];
                    final isSelected = _selectedCarIds.contains(car.carId);
                    final canSelect = _selectedCarIds.length < _maxSelection || isSelected;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      color: isSelected ? Colors.blue.shade50 : null,
                      child: CheckboxListTile(
                        value: isSelected,
                        onChanged: canSelect
                            ? (value) {
                                setState(() {
                                  if (value == true) {
                                    _selectedCarIds.add(car.carId);
                                  } else {
                                    _selectedCarIds.remove(car.carId);
                                  }
                                });
                              }
                            : null,
                        title: Text(
                          car.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${car.vehicleType} • \$${car.pricePerDay.toStringAsFixed(0)}/day',
                        ),
                        secondary: car.images.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  base64Decode(car.images.first),
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: 60,
                                      height: 60,
                                      color: Colors.grey.shade300,
                                      child: const Icon(Icons.directions_car),
                                    );
                                  },
                                ),
                              )
                            : Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.directions_car),
                              ),
                        isThreeLine: false,
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

