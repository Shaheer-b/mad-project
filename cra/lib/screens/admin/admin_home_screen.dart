import 'package:flutter/material.dart';

import 'admin_bookings_screen.dart';
import 'add_car_screen.dart';
import 'user_management_screen.dart';
import 'reviews_management_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
      final pages = [
      const AddCarScreen(),
      const AdminBookingsScreen(),
      const UserManagementScreen(),
      const ReviewsManagementScreen(),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Admin Panel')),
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_car_filled_outlined),
            label: 'Add Car',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt_outlined),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outlined),
            label: 'Users',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.reviews_outlined),
            label: 'Reviews',
          ),
        ],
      ),
    );
  }
}
