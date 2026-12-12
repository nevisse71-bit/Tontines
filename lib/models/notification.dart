import 'package:cloud_firestore/cloud_firestore.dart';

class Notification {
  final String id;
  final String recipientId; // المستقبل (عضو أو مشرف)
  final String type; // 'payment_fail', 'payment_late', 'payment_received', 'withdrawal_ready', 'vote_result', 'system'
  final String title;
  final String message;
  final String? relatedCycleId;
  final String? relatedPaymentId;
  final String? relatedWithdrawalId;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;
  final Map<String, dynamic>? metadata; // بيانات إضافية

  Notification({
    required this.id,
    required this.recipientId,
    required this.type,
    required this.title,
    required this.message,
    this.relatedCycleId,
    this.relatedPaymentId,
    this.relatedWithdrawalId,
    this.isRead = false,
    required this.createdAt,
    this.readAt,
    this.metadata,
  });

  factory Notification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Notification(
      id: doc.id,
      recipientId: data['recipientId'] ?? '',
      type: data['type'] ?? 'system',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      relatedCycleId: data['relatedCycleId'],
      relatedPaymentId: data['relatedPaymentId'],
      relatedWithdrawalId: data['relatedWithdrawalId'],
      isRead: data['isRead'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      readAt: (data['readAt'] as Timestamp?)?.toDate(),
      metadata: data['metadata'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'recipientId': recipientId,
      'type': type,
      'title': title,
      'message': message,
      'relatedCycleId': relatedCycleId,
      'relatedPaymentId': relatedPaymentId,
      'relatedWithdrawalId': relatedWithdrawalId,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
      'readAt': readAt != null ? Timestamp.fromDate(readAt!) : null,
      'metadata': metadata,
    };
  }

  Notification copyWith({
    String? id,
    String? recipientId,
    String? type,
    String? title,
    String? message,
    String? relatedCycleId,
    String? relatedPaymentId,
    String? relatedWithdrawalId,
    bool? isRead,
    DateTime? createdAt,
    DateTime? readAt,
    Map<String, dynamic>? metadata,
  }) {
    return Notification(
      id: id ?? this.id,
      recipientId: recipientId ?? this.recipientId,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      relatedCycleId: relatedCycleId ?? this.relatedCycleId,
      relatedPaymentId: relatedPaymentId ?? this.relatedPaymentId,
      relatedWithdrawalId: relatedWithdrawalId ?? this.relatedWithdrawalId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt ?? this.readAt,
      metadata: metadata ?? this.metadata,
    );
  }
}
