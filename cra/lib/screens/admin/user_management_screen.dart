import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../bloc/auth/auth_cubit.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();
    final currentUserId = context.read<AuthCubit>().currentUser?.uid ?? '';

    return StreamBuilder<List<UserModel>>(
      stream: firestore.streamAllUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          print('❌ [UserManagementScreen] Error loading users: ${snapshot.error}');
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
        final users = snapshot.data ?? [];
        if (users.isEmpty) {
          return const Center(
            child: Text('No users found.'),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final user = users[index];
            final isCurrentUser = user.userId == currentUserId;

            return Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: user.isAdmin
                      ? Colors.purple
                      : (user.profilePicture.isNotEmpty
                          ? null
                          : Colors.blue),
                  backgroundImage: user.profilePicture.isNotEmpty
                      ? null // Will need to decode base64, simplified for now
                      : null,
                  child: user.profilePicture.isEmpty
                      ? Text(
                          user.fullName.isNotEmpty
                              ? user.fullName[0].toUpperCase()
                              : user.email[0].toUpperCase(),
                          style: const TextStyle(color: Colors.white),
                        )
                      : null,
                ),
                title: Text(
                  user.fullName.isNotEmpty ? user.fullName : user.email,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.email),
                    if (user.phoneNumber.isNotEmpty)
                      Text('Phone: ${user.phoneNumber}'),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (user.isAdmin)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.purple.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'ADMIN',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.purple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (user.isDisabled)
                          Container(
                            margin: const EdgeInsets.only(left: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'DISABLED',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (isCurrentUser)
                          Container(
                            margin: const EdgeInsets.only(left: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'YOU',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Verification Status
                    Row(
                      children: [
                        if (user.verificationStatus == 'verified')
                          Row(
                            children: [
                              const Icon(Icons.check_circle, size: 16, color: Colors.green),
                              const SizedBox(width: 4),
                              const Text(
                                'Verified',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.green,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          )
                        else if (user.verificationStatus == 'failed')
                          Row(
                            children: [
                              const Icon(Icons.warning, size: 16, color: Colors.orange),
                              const SizedBox(width: 4),
                              const Text(
                                'Verification Failed',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          )
                        else if (user.verificationStatus == 'pending')
                          Row(
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                'Pending',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          )
                        else
                          Row(
                            children: [
                              const Icon(Icons.cancel, size: 16, color: Colors.grey),
                              const SizedBox(width: 4),
                              const Text(
                                'Not Verified',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
                trailing: isCurrentUser
                    ? const Text(
                        'Current User',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      )
                    : PopupMenuButton<String>(
                        onSelected: (value) async {
                          try {
                            if (value == 'disable') {
                              await _disableUser(context, firestore, user);
                            } else if (value == 'enable') {
                              await _enableUser(context, firestore, user);
                            } else if (value == 'delete') {
                              await _deleteUser(context, firestore, user);
                            }
                          } catch (e, stackTrace) {
                            print('❌ [UserManagementScreen] Error: $e');
                            print('📍 Stack trace: $stackTrace');
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }
                        },
                        itemBuilder: (context) => [
                          if (user.isDisabled)
                            const PopupMenuItem(
                              value: 'enable',
                              child: Text('Enable User'),
                            )
                          else
                            const PopupMenuItem(
                              value: 'disable',
                              child: Text('Disable User'),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Delete User',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _disableUser(
    BuildContext context,
    FirestoreService firestore,
    UserModel user,
  ) async {
    try {
      print('🔄 [UserManagementScreen] Disabling user: ${user.userId}');
      await firestore.disableUser(user.userId);
      print('✅ [UserManagementScreen] User disabled successfully');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User disabled')),
        );
      }
    } catch (e, stackTrace) {
      print('❌ [UserManagementScreen] Error disabling user: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> _enableUser(
    BuildContext context,
    FirestoreService firestore,
    UserModel user,
  ) async {
    try {
      print('🔄 [UserManagementScreen] Enabling user: ${user.userId}');
      await firestore.enableUser(user.userId);
      print('✅ [UserManagementScreen] User enabled successfully');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User enabled')),
        );
      }
    } catch (e, stackTrace) {
      print('❌ [UserManagementScreen] Error enabling user: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> _deleteUser(
    BuildContext context,
    FirestoreService firestore,
    UserModel user,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text(
          'Are you sure you want to delete ${user.fullName.isNotEmpty ? user.fullName : user.email}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      print('🔄 [UserManagementScreen] Deleting user: ${user.userId}');
      await firestore.deleteUser(user.userId);
      print('✅ [UserManagementScreen] User deleted successfully');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User deleted')),
        );
      }
    } catch (e, stackTrace) {
      print('❌ [UserManagementScreen] Error deleting user: $e');
      print('📍 Stack trace: $stackTrace');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting user: $e')),
        );
      }
    }
  }
}

