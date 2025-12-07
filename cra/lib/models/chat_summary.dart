import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class ChatSummary extends Equatable {
  final String userId;
  final String userName;
  final String userEmail;
  final String lastMessage;
  final bool lastSenderIsAdmin;
  final int unreadAdminCount;
  final int unreadUserCount;
  final DateTime updatedAt;

  const ChatSummary({
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.lastMessage,
    required this.lastSenderIsAdmin,
    required this.unreadAdminCount,
    required this.unreadUserCount,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'lastMessage': lastMessage,
      'lastSenderIsAdmin': lastSenderIsAdmin,
      'unreadAdminCount': unreadAdminCount,
      'unreadUserCount': unreadUserCount,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory ChatSummary.fromDoc(String id, Map<String, dynamic> data) {
    return ChatSummary(
      userId: id,
      userName: data['userName'] ?? '',
      userEmail: data['userEmail'] ?? '',
      lastMessage: data['lastMessage'] ?? '',
      lastSenderIsAdmin: data['lastSenderIsAdmin'] ?? false,
      unreadAdminCount: (data['unreadAdminCount'] ?? 0) as int,
      unreadUserCount: (data['unreadUserCount'] ?? 0) as int,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        userId,
        userName,
        userEmail,
        lastMessage,
        lastSenderIsAdmin,
        unreadAdminCount,
        unreadUserCount,
        updatedAt,
      ];
}

