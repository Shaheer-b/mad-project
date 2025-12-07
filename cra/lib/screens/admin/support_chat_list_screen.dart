import 'package:flutter/material.dart';

import '../../models/chat_summary.dart';
import '../../services/firestore_service.dart';
import '../chat/support_chat_screen.dart';

class SupportChatListScreen extends StatelessWidget {
  const SupportChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Support Chats')),
      body: StreamBuilder<List<ChatSummary>>(
        stream: firestore.streamChatSummaries(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading chats: ${snapshot.error}'),
            );
          }
          final chats = snapshot.data ?? [];
          if (chats.isEmpty) {
            return const Center(
              child: Text('No support chats yet.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: chats.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final chat = chats[index];
              final unread = chat.unreadAdminCount;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      chat.userName.isNotEmpty
                          ? chat.userName[0].toUpperCase()
                          : chat.userEmail[0].toUpperCase(),
                    ),
                  ),
                  title: Text(
                    chat.userName.isNotEmpty
                        ? chat.userName
                        : chat.userEmail,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    chat.lastMessage.isNotEmpty
                        ? chat.lastMessage
                        : 'No messages yet',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: unread > 0
                      ? CircleAvatar(
                          radius: 12,
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          child: Text(
                            unread.toString(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : null,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SupportChatScreen(
                          userId: chat.userId,
                          userName: chat.userName,
                          userEmail: chat.userEmail,
                          isAdminView: true,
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

