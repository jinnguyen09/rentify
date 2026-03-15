import 'package:cloud_firestore/cloud_firestore.dart';

class GeneralNotification {
  final String id;
  final String userId;
  final String role; 
  final String type; 
  final String title;
  final String content;
  final String? relatedId; 
  final bool isRead;
  final DateTime createdAt;

  GeneralNotification({
    required this.id,
    required this.userId,
    required this.role,
    required this.type,
    required this.title,
    required this.content,
    this.relatedId,
    this.isRead = false,
    required this.createdAt,
  });

  factory GeneralNotification.fromMap(Map<String, dynamic> data, String id) {
    return GeneralNotification(
      id: id,
      userId: data['userId'] as String? ?? '',
      role: data['role'] as String? ?? 'tenant',
      type: data['type'] as String? ?? 'general',
      title: data['title'] as String? ?? 'Thông báo',
      content: data['content'] as String? ?? '',
      relatedId: data['relatedId'] as String?,
      isRead: data['isRead'] as bool? ?? false,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'role': role,
      'type': type,
      'title': title,
      'content': content,
      if (relatedId != null) 'relatedId': relatedId,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  GeneralNotification copyWith({
    String? id,
    String? userId,
    String? role,
    String? type,
    String? title,
    String? content,
    String? relatedId,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return GeneralNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      role: role ?? this.role,
      type: type ?? this.type,
      title: title ?? this.title,
      content: content ?? this.content,
      relatedId: relatedId ?? this.relatedId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'AppNotification(id: $id, title: $title, type: $type, isRead: $isRead, createdAt: $createdAt)';
  }
}

