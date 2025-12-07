import 'package:flutter/material.dart';
import '../services/firestore_service.dart';

class ChatBadge extends StatelessWidget {
  final Widget child;

  const ChatBadge({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return StreamBuilder(
      stream: firestore.streamChatSummaries(),
      builder: (context, snapshot) {
        final chats = snapshot.data ?? [];
        final totalUnread = chats.fold<int>(
          0,
          (sum, chat) => sum + chat.unreadAdminCount,
        );

        if (totalUnread == 0) {
          return child;
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                child: Text(
                  totalUnread > 99 ? '99+' : totalUnread.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

