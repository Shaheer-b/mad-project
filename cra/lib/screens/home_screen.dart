import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth/auth_cubit.dart';
import '../models/user_model.dart';
import '../widgets/car_carousel_widget.dart';
import '../widgets/chat_badge.dart';
import '../widgets/notification_badge.dart';
import 'admin/admin_home_screen.dart';
import 'admin/support_chat_list_screen.dart';
import 'bookings_screen.dart';
import 'car_list_screen.dart';
import 'chat/support_chat_screen.dart';
import 'comparison_selection_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'saved_comparisons_screen.dart';
import 'wishlist_screen.dart';

class HomeScreen extends StatefulWidget {
  final UserModel user;
  final bool isAdmin;

  const HomeScreen({super.key, required this.user, required this.isAdmin});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // Different navigation for admin vs regular user
    if (widget.isAdmin) {
      // Admin sees: Cars, Admin Panel (which has its own sub-navigation)
      final adminScreens = <Widget>[
        const CarListScreen(),
        const AdminHomeScreen(),
      ];

      final adminItems = <BottomNavigationBarItem>[
        const BottomNavigationBarItem(
          icon: Icon(Icons.directions_car_filled_outlined),
          label: 'Cars',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.admin_panel_settings_outlined),
          label: 'Admin',
        ),
      ];

      return Scaffold(
        appBar: AppBar(
          title: const Text('DriveEase - Admin'),
          actions: [
            IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SupportChatListScreen(),
                  ),
                );
              },
              icon: const ChatBadge(
                child: Icon(Icons.support_agent_outlined),
              ),
              tooltip: 'Support Chats',
            ),
            IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => NotificationsScreen(userId: widget.user.userId),
                  ),
                );
              },
              icon: NotificationBadge(
                userId: widget.user.userId,
                child: const Icon(Icons.notifications_outlined),
              ),
              tooltip: 'Notifications',
            ),
            IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProfileScreen(userId: widget.user.userId),
                  ),
                );
              },
              icon: const Icon(Icons.person_outline),
              tooltip: 'Profile',
            ),
            IconButton(
              onPressed: () {
                context.read<AuthCubit>().signOut();
              },
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
            ),
          ],
        ),
        body: IndexedStack(
          index: _index,
          children: adminScreens,
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _index,
          onTap: (i) => setState(() => _index = i),
          items: adminItems,
        ),
      );
    }

    // Regular user sees: Cars (with carousel), My Bookings, Wishlist
    final userScreens = <Widget>[
      _UserHomeScreen(userId: widget.user.userId),
      BookingsScreen(userId: widget.user.userId),
      WishlistScreen(userId: widget.user.userId),
    ];

    final userItems = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.directions_car_filled_outlined),
        label: 'Cars',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.calendar_month_outlined),
        label: 'My Bookings',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.favorite_outline),
        label: 'Wishlist',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('DriveEase'),
        actions: [
          IconButton(
            icon: const Icon(Icons.compare_arrows),
            tooltip: 'Compare Cars',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ComparisonSelectionScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Saved Comparisons',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SavedComparisonsScreen(userId: widget.user.userId),
                ),
              );
            },
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SupportChatScreen(
                    userId: widget.user.userId,
                    userName: widget.user.fullName.isNotEmpty
                        ? widget.user.fullName
                        : widget.user.email,
                    userEmail: widget.user.email,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.support_agent_outlined),
            tooltip: 'Support Chat',
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => NotificationsScreen(userId: widget.user.userId),
                ),
              );
            },
            icon: NotificationBadge(
              userId: widget.user.userId,
              child: const Icon(Icons.notifications_outlined),
            ),
            tooltip: 'Notifications',
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(userId: widget.user.userId),
                ),
              );
            },
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
          ),
          IconButton(
            onPressed: () {
              context.read<AuthCubit>().signOut();
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: userScreens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: userItems,
      ),
    );
  }
}

class _UserHomeScreen extends StatelessWidget {
  final String userId;

  const _UserHomeScreen({required this.userId});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const CarCarouselWidget(),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'All Cars',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const Expanded(
          child: CarListScreen(),
        ),
      ],
    );
  }
}
