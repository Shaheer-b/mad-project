import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/comparison_model.dart';
import '../services/firestore_service.dart';
import 'car_comparison_screen.dart';

class SavedComparisonsScreen extends StatelessWidget {
  final String userId;

  const SavedComparisonsScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Comparisons'),
      ),
      body: StreamBuilder<List<ComparisonModel>>(
        stream: firestore.streamUserComparisons(userId),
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

          final comparisons = snapshot.data ?? [];

          if (comparisons.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.compare_arrows,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No saved comparisons',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create a comparison to save it here',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: comparisons.length,
            itemBuilder: (context, index) {
              final comparison = comparisons[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.compare_arrows, color: Colors.blue),
                  title: Text(
                    comparison.name ?? 'Unnamed Comparison',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${comparison.carIds.length} cars'),
                      Text(
                        'Updated: ${DateFormat('MMM dd, yyyy').format(comparison.updatedAt ?? comparison.createdAt)}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CarComparisonScreen(
                          carIds: comparison.carIds,
                          savedComparison: comparison,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

