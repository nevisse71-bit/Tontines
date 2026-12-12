import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification.dart' as models;

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _notificationsCollection =>
      _db.collection('notifications');

  // إنشاء إشعار جديد
  Future<String> createNotification({
    required String recipientId,
    required String type,
    required String title,
    required String message,
    String? relatedCycleId,
    String? relatedPaymentId,
    String? relatedWithdrawalId,
    Map<String, dynamic>? metadata,
  }) async {
    final notification = models.Notification(
      id: '',
      recipientId: recipientId,
      type: type,
      title: title,
      message: message,
      relatedCycleId: relatedCycleId,
      relatedPaymentId: relatedPaymentId,
      relatedWithdrawalId: relatedWithdrawalId,
      createdAt: DateTime.now(),
      metadata: metadata,
    );

    final docRef = await _notificationsCollection.add(notification.toFirestore());
    print('🔔 Notification created: $type for $recipientId');
    return docRef.id;
  }

  // الحصول على إشعارات المستخدم
  Stream<List<models.Notification>> getUserNotifications(String userId) {
    return _notificationsCollection
        .where('recipientId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => models.Notification.fromFirestore(doc))
            .toList());
  }

  // الحصول على الإشعارات غير المقروءة فقط
  Stream<List<models.Notification>> getUnreadNotifications(String userId) {
    return _notificationsCollection
        .where('recipientId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => models.Notification.fromFirestore(doc))
            .toList());
  }

  // تحديث حالة الإشعار إلى مقروء
  Future<void> markAsRead(String notificationId) async {
    await _notificationsCollection.doc(notificationId).update({
      'isRead': true,
      'readAt': Timestamp.now(),
    });
  }

  // حذف إشعار
  Future<void> deleteNotification(String notificationId) async {
    await _notificationsCollection.doc(notificationId).delete();
  }

  // إرسال إشعار عند فشل الدفع
  Future<void> notifyPaymentFailed(
      String memberId, String cycleId, String paymentId, int amount) async {
    await createNotification(
      recipientId: memberId,
      type: 'payment_fail',
      title: '❌ فشل الدفع',
      message: 'فشل تحويلك بقيمة $amount. يرجى المحاولة مرة أخرى.',
      relatedCycleId: cycleId,
      relatedPaymentId: paymentId,
    );
  }

  // إرسال إشعار عند تأخر الدفع
  Future<void> notifyPaymentLate(
      String memberId, String cycleId, int amount, int daysLate) async {
    await createNotification(
      recipientId: memberId,
      type: 'payment_late',
      title: '⏰ دفع متأخر',
      message: 'حصتك بقيمة $amount متأخرة بـ $daysLate أيام. يرجى الدفع فوراً.',
      relatedCycleId: cycleId,
    );
  }

  // إرسال إشعار عند استقبال الدفع
  Future<void> notifyPaymentReceived(
      String memberId, String cycleId, int amount) async {
    await createNotification(
      recipientId: memberId,
      type: 'payment_received',
      title: '✅ تم استقبال الدفع',
      message: 'شكراً! تم تأكيد دفعك بقيمة $amount.',
      relatedCycleId: cycleId,
    );
  }

  // إرسال إشعار عند استحقاق السحب
  Future<void> notifyWithdrawalReady(String beneficiaryId, String cycleId,
      int amount, int withdrawalOrder) async {
    await createNotification(
      recipientId: beneficiaryId,
      type: 'withdrawal_ready',
      title: '💰 استحقاق السحب',
      message:
          'حان دورك! يمكنك سحب $amount (الدفعة #$withdrawalOrder من الدورة).',
      relatedCycleId: cycleId,
      metadata: {'amount': amount, 'order': withdrawalOrder},
    );
  }

  // إرسال إشعار بنتيجة التصويت
  Future<void> notifyVoteResult(String memberId, String cycleId, String topic,
      String result, String winningOption) async {
    await createNotification(
      recipientId: memberId,
      type: 'vote_result',
      title: '🗳️ نتيجة التصويت',
      message: 'انتهى التصويت على: $topic. النتيجة: $winningOption',
      relatedCycleId: cycleId,
      metadata: {'topic': topic, 'result': result, 'winner': winningOption},
    );
  }

  // إرسال إشعار جماعي للمشرف
  Future<void> sendBulkNotification({
    required List<String> recipientIds,
    required String type,
    required String title,
    required String message,
    String? relatedCycleId,
  }) async {
    for (String recipientId in recipientIds) {
      await createNotification(
        recipientId: recipientId,
        type: type,
        title: title,
        message: message,
        relatedCycleId: relatedCycleId,
      );
    }
    print('📢 Bulk notification sent to ${recipientIds.length} users');
  }

  // الحصول على عدد الإشعارات غير المقروءة
  Future<int> getUnreadCount(String userId) async {
    try {
      final snapshot = await _notificationsCollection
          .where('recipientId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      print('Error getting unread count: $e');
      return 0;
    }
  }
}
