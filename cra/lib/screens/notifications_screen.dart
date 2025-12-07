import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../bloc/auth/auth_cubit.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import 'admin/admin_bookings_screen.dart';
import 'bookings_screen.dart';
import 'chat/support_chat_screen.dart';

class NotificationsScreen extends StatelessWidget {
  final String userId;

  const NotificationsScreen({super.key, required this.userId});

  Future<void> _handleNotificationTap(
    BuildContext context,
    Map<String, dynamic> notif,
    FirestoreService firestore,
  ) async {
    print('🔄 [NotificationsScreen] Handling notification tap');
    print('📋 Notification data: type=${notif['type']}, targetId=${notif['targetId']}, read=${notif['read']}');
    
    // Mark as read first
    if (!(notif['read'] ?? false)) {
      try {
        await firestore.markNotificationAsRead(notif['id']);
        print('✅ [NotificationsScreen] Notification marked as read');
      } catch (e) {
        print('❌ [NotificationsScreen] Error marking notification as read: $e');
      }
    }

    String? type = notif['type'] as String?;
    String? targetId = notif['targetId'] as String?;
    
    // Treat empty string as null
    if (targetId != null && targetId.isEmpty) {
      targetId = null;
    }

    // Fallback: Try to infer type from notification content for old notifications
    if (type == null || targetId == null || targetId.isEmpty) {
      print('⚠️ [NotificationsScreen] Notification missing type or targetId - trying to infer from content');
      final title = (notif['title'] as String?)?.toLowerCase() ?? '';
      final body = (notif['body'] as String?)?.toLowerCase() ?? '';
      
      // Infer type from title/body
      if (title.contains('chat') || title.contains('support') || title.contains('message') || 
          body.contains('chat') || body.contains('support') || body.contains('replied')) {
        type = 'chat';
        // For chat, targetId is the current userId (user's own chat)
        targetId = userId;
        print('✅ [NotificationsScreen] Inferred type: chat, using userId as targetId');
      } else if (title.contains('booking') || title.contains('rental') || 
                 body.contains('booking') || body.contains('car')) {
        type = 'booking';
        // For booking, we can't navigate to a specific booking without bookingId
        // So we'll just navigate to the bookings list without highlighting
        targetId = null; // Don't set targetId - will navigate to list view
        print('✅ [NotificationsScreen] Inferred type: booking (will open bookings list)');
      } else {
        print('⚠️ [NotificationsScreen] Could not infer notification type - cannot navigate');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('This notification cannot be opened. It may be an older notification.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        return;
      }
    }

    if (!context.mounted) {
      print('⚠️ [NotificationsScreen] Context not mounted');
      return;
    }
    
    print('🚀 [NotificationsScreen] Navigating to $type with targetId: $targetId');

    switch (type) {
      case 'chat':
        // Navigate to chat screen
        print('💬 [NotificationsScreen] Opening chat notification');
        final authState = context.read<AuthCubit>().state;
        if (authState is AuthAuthenticated) {
          final user = authState.user as UserModel;
          // For chat notifications:
          // - If admin: targetId is the userId of the user who sent the message
          // - If user: targetId is their own userId
          final chatUserId = authState.isAdmin && targetId != null ? targetId : userId;
          print('👤 [NotificationsScreen] Chat userId: $chatUserId, isAdmin: ${authState.isAdmin}');
          
          // Get user info for admin view
          String chatUserName = user.fullName.isNotEmpty ? user.fullName : user.email;
          String chatUserEmail = user.email;
          
          if (authState.isAdmin && targetId != null && targetId != userId) {
            // Admin viewing another user's chat - fetch user info from Firestore
            print('🔍 [NotificationsScreen] Fetching user info for admin chat view');
            try {
              final chatUser = await firestore.getUser(targetId);
              if (chatUser != null) {
                chatUserName = chatUser.fullName.isNotEmpty ? chatUser.fullName : chatUser.email;
                chatUserEmail = chatUser.email;
                print('✅ [NotificationsScreen] User info fetched: $chatUserName');
              } else {
                print('⚠️ [NotificationsScreen] User not found, using fallback');
                // Fallback: try to extract from notification body
                final bodyParts = (notif['body'] as String?)?.split(':');
                if (bodyParts != null && bodyParts.isNotEmpty) {
                  chatUserName = bodyParts.first.trim();
                }
              }
            } catch (e) {
              print('❌ [NotificationsScreen] Error fetching user info: $e');
              // Use fallback from notification body
              final bodyParts = (notif['body'] as String?)?.split(':');
              if (bodyParts != null && bodyParts.isNotEmpty) {
                chatUserName = bodyParts.first.trim();
              }
            }
          }
          
          if (context.mounted) {
            print('🚀 [NotificationsScreen] Navigating to SupportChatScreen');
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SupportChatScreen(
                  userId: chatUserId,
                  userName: chatUserName,
                  userEmail: chatUserEmail,
                  isAdminView: authState.isAdmin,
                ),
              ),
            );
            print('✅ [NotificationsScreen] Navigation completed');
          } else {
            print('⚠️ [NotificationsScreen] Context not mounted, cannot navigate');
          }
        } else {
          print('❌ [NotificationsScreen] User not authenticated');
        }
        break;

      case 'booking':
        // Navigate to bookings screen with specific booking highlighted (if targetId provided)
        print('📅 [NotificationsScreen] Opening booking notification');
        print('📋 Booking targetId: $targetId');
        final authState = context.read<AuthCubit>().state;
        if (authState is AuthAuthenticated) {
          if (context.mounted) {
            String? bookingIdToHighlight;
            
            // Validate targetId - it should be a bookingId, not a userId
            // Firebase UIDs are exactly 28 characters
            // If targetId is exactly 28 chars, it's likely a userId, not a bookingId
            if (targetId != null && targetId.isNotEmpty) {
              // Check if it looks like a Firebase UID (userId)
              if (targetId.length == 28) {
                print('⚠️ [NotificationsScreen] targetId is 28 chars (looks like userId), ignoring: $targetId');
                bookingIdToHighlight = null;
              } else if (targetId.length < 10) {
                print('⚠️ [NotificationsScreen] targetId too short ($targetId.length chars), ignoring');
                bookingIdToHighlight = null;
              } else {
                // Use it as bookingId - the booking screen will handle if it doesn't exist
                bookingIdToHighlight = targetId;
                print('✅ [NotificationsScreen] Using targetId as bookingId: $targetId');
              }
            } else {
              print('ℹ️ [NotificationsScreen] No targetId provided, will open bookings list without highlight');
            }
            
            // Admins see admin bookings screen, users see their own bookings
            if (authState.isAdmin) {
              print('🚀 [NotificationsScreen] Navigating to AdminBookingsScreen${bookingIdToHighlight != null ? " with bookingId: $bookingIdToHighlight" : " (no highlight)"}');
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AdminBookingsScreen(
                    highlightBookingId: bookingIdToHighlight,
                  ),
                ),
              );
            } else {
              print('🚀 [NotificationsScreen] Navigating to BookingsScreen${bookingIdToHighlight != null ? " with bookingId: $bookingIdToHighlight" : " (no highlight)"}');
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BookingsScreen(
                    userId: userId,
                    highlightBookingId: bookingIdToHighlight,
                  ),
                ),
              );
            }
            print('✅ [NotificationsScreen] Navigation to bookings completed');
          } else {
            print('⚠️ [NotificationsScreen] Context not mounted, cannot navigate');
          }
        } else {
          print('❌ [NotificationsScreen] User not authenticated');
        }
        break;

      default:
        // Unknown type, do nothing
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: firestore.streamNotifications(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            print('❌ [NotificationsScreen] Error loading notifications: ${snapshot.error}');
            if (snapshot.error is Error) {
              print('📍 Stack trace: ${(snapshot.error as Error).stackTrace}');
            }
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
          final notifications = snapshot.data ?? [];
          if (notifications.isEmpty) {
            return const Center(
              child: Text('No notifications yet.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final notif = notifications[index];
              final read = notif['read'] ?? false;
              final createdAt = (notif['createdAt'] as dynamic)?.toDate() ?? DateTime.now();

              String? type = notif['type'] as String?;
              String? targetId = notif['targetId'] as String?;
              
              // Treat empty string as null
              if (targetId != null && targetId.isEmpty) {
                targetId = null;
              }
              
              // Fallback: Try to infer type from notification content for old notifications
              if (type == null || targetId == null || targetId.isEmpty) {
                final title = (notif['title'] as String?)?.toLowerCase() ?? '';
                final body = (notif['body'] as String?)?.toLowerCase() ?? '';
                
                // Infer type from title/body
                if (title.contains('chat') || title.contains('support') || title.contains('message') || 
                    body.contains('chat') || body.contains('support') || body.contains('replied')) {
                  type = 'chat';
                  targetId = userId; // Use current userId for chat
                } else if (title.contains('booking') || title.contains('rental') || 
                           body.contains('booking') || body.contains('car')) {
                  type = 'booking';
                  targetId = userId; // Use current userId for booking
                }
              }
              
              final hasNavigation = type != null && targetId != null;
              
              // Debug logging
              if (notif['type'] == null && notif['targetId'] == null && type == null) {
                print('⚠️ [NotificationsScreen] Notification missing type or targetId and could not infer: type=${notif['type']}, targetId=${notif['targetId']}');
              } else if (notif['type'] == null && type != null) {
                print('✅ [NotificationsScreen] Inferred notification type: $type (from content)');
              }

              return InkWell(
                onTap: () async {
                  print('👆 [NotificationsScreen] Notification tapped');
                  print('📋 Notification: type=$type, targetId=$targetId, hasNavigation=$hasNavigation');
                  
                  // Navigate if has navigation (this will also mark as read)
                  if (hasNavigation) {
                    await _handleNotificationTap(context, notif, firestore);
                  } else {
                    // Just mark as read if no navigation
                    if (!read) {
                      try {
                        print('🔄 [NotificationsScreen] Marking notification as read (no navigation)');
                        await firestore.markNotificationAsRead(notif['id']);
                        print('✅ [NotificationsScreen] Notification marked as read');
                      } catch (e) {
                        print('❌ [NotificationsScreen] Error marking notification as read: $e');
                      }
                    }
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Card(
                  color: read ? null : Colors.blue.shade50,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: read ? Colors.grey : Colors.blue,
                      child: Icon(
                        type == 'chat'
                            ? Icons.chat
                            : type == 'booking'
                                ? Icons.calendar_today
                                : Icons.notifications,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(
                      notif['title'] ?? '',
                      style: TextStyle(
                        fontWeight: read ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(notif['body'] ?? ''),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat.yMMMd().add_jm().format(createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    trailing: !read
                        ? IconButton(
                            icon: const Icon(Icons.check),
                            onPressed: () async {
                              try {
                                print('🔄 [NotificationsScreen] Marking notification as read: ${notif['id']}');
                                await firestore.markNotificationAsRead(notif['id']);
                                print('✅ [NotificationsScreen] Notification marked as read');
                              } catch (e, stackTrace) {
                                print('❌ [NotificationsScreen] Error marking notification as read: $e');
                                print('📍 Stack trace: $stackTrace');
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Failed to mark as read: $e')),
                                  );
                                }
                              }
                            },
                          )
                        : null,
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
