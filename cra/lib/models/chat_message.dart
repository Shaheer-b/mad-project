import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class ChatMessage extends Equatable {
  final String messageId;
  final String userId;
  final String senderId;
  final String senderName;
  final String message;
  final bool isAdminSender;
  final bool read;
  final DateTime createdAt;

  const ChatMessage({
    required this.messageId,
    required this.userId,
    required this.senderId,
    required this.senderName,
    required this.message,
    required this.isAdminSender,
    required this.read,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'senderId': senderId,
      'senderName': senderName,
      'message': message,
      'isAdminSender': isAdminSender,
      'read': read,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ChatMessage.fromDoc(String id, Map<String, dynamic> data) {
    return ChatMessage(
      messageId: id,
      userId: data['userId'] ?? '',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      message: data['message'] ?? '',
      isAdminSender: data['isAdminSender'] ?? false,
      read: data['read'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  ChatMessage copyWith({
    bool? read,
  }) {
    return ChatMessage(
      messageId: messageId,
      userId: userId,
      senderId: senderId,
      senderName: senderName,
      message: message,
      isAdminSender: isAdminSender,
      read: read ?? this.read,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        messageId,
        userId,
        senderId,
        senderName,
        message,
        isAdminSender,
        read,
        createdAt,
      ];
}

