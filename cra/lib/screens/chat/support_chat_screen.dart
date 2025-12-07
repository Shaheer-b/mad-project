import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/auth/auth_cubit.dart';
import '../../models/chat_message.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';

class SupportChatScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final String userEmail;
  final bool isAdminView;

  const SupportChatScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.userEmail,
    this.isAdminView = false,
  });

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _messageController = TextEditingController();
  final _firestore = FirestoreService();
  bool _sending = false;

  UserModel? get _currentUser {
    final state = context.read<AuthCubit>().state;
    if (state is AuthAuthenticated) {
      return state.user as UserModel;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    // Mark messages from the other side as read when opening
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.isAdminView) {
        _firestore.markUserMessagesAsRead(widget.userId);
      } else {
        _firestore.markAdminMessagesAsRead(widget.userId);
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;
    final sender = _currentUser;
    if (sender == null) return;

    setState(() => _sending = true);
    try {
      await _firestore.sendChatMessage(
        userId: widget.userId,
        senderId: sender.userId,
        senderName: sender.fullName.isNotEmpty ? sender.fullName : sender.email,
        senderIsAdmin: widget.isAdminView,
        message: text,
        userName: widget.userName,
        userEmail: widget.userEmail,
      );
      _messageController.clear();
    } catch (e, stackTrace) {
      print('❌ [SupportChatScreen] Error sending message: $e');
      print('📍 Stack trace: $stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isAdminView
        ? 'Chat with ${widget.userName.isNotEmpty ? widget.userName : widget.userEmail}'
        : 'Support Chat';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _firestore.streamChatMessages(widget.userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data ?? [];
                if (messages.any(
                  (m) =>
                      (widget.isAdminView ? !m.isAdminSender : m.isAdminSender) &&
                      !m.read,
                )) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (widget.isAdminView) {
                      _firestore.markUserMessagesAsRead(widget.userId);
                    } else {
                      _firestore.markAdminMessagesAsRead(widget.userId);
                    }
                  });
                }

                if (messages.isEmpty) {
                  return const Center(
                    child: Text('Start the conversation to reach support.'),
                  );
                }

                return ListView.builder(
                  reverse: true, // Show newest messages at bottom
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    // Reverse index to show newest at bottom
                    final msg = messages[messages.length - 1 - index];
                    final isMine = widget.isAdminView
                        ? msg.isAdminSender
                        : !msg.isAdminSender;
                    return Align(
                      alignment:
                          isMine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 8,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMine
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.isAdminView && !isMine)
                              Text(
                                msg.senderName,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                ),
                              ),
                            Text(
                              msg.message,
                              style: TextStyle(
                                color: isMine ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _formatTimestamp(msg.createdAt),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMine
                                        ? Colors.white70
                                        : Colors.black54,
                                  ),
                                ),
                                if (isMine) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    msg.read
                                        ? Icons.done_all
                                        : Icons.done,
                                    size: 14,
                                    color: msg.read
                                        ? Colors.blue.shade300
                                        : Colors.white70,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      decoration: const InputDecoration(
                        hintText: 'Type your message...',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _sending ? null : _sendMessage,
                    child: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime date) {
    final now = DateTime.now();
    if (now.difference(date).inDays == 0) {
      return TimeOfDay.fromDateTime(date).format(context);
    }
    return '${date.month}/${date.day}/${date.year}';
  }
}

