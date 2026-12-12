import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payment.dart';
import 'notification_service.dart';
import 'withdrawal_service.dart';

class PaymentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();
  late final WithdrawalService _withdrawalService = WithdrawalService();

  CollectionReference<Map<String, dynamic>> get _paymentsCollection =>
      _db.collection('payments');

  Future<String> recordPayment({
    required String cycleId,
    required String memberId,
    required int amount,
    required String? receiptUrl,
    required String? notes,
  }) async {
    // الآن: تسجيل الدفع واعتباره معتمداً تلقائياً (بدون حاجة لمدقق/مشرف)
    print('💳 Recording & auto-approving payment for member: $memberId');
    
    // حساب رقم الدورة الصحيح
    final roundNumber = await _calculatePaymentRound(cycleId, memberId);
    print('📍 Calculated round number: $roundNumber');
    
    final dueDate = DateTime.now().add(Duration(days: 7));

    final newPayment = Payment(
      id: '',
      cycleId: cycleId,
      memberId: memberId,
      amount: amount,
      status: 'approved', // معتمد تلقائياً
      receiptUrl: receiptUrl,
      notes: notes,
      createdAt: DateTime.now(),
      verifiedAt: DateTime.now(),
      paidAt: DateTime.now(),
      dueDate: dueDate,
      verifiedBy: memberId,
      retryCount: 0,
      roundNumber: roundNumber,
    );

    final docRef = await _paymentsCollection.add(newPayment.toFirestore());
    print('✅ Payment recorded and approved: ${docRef.id} (round $roundNumber)');

    // إشعار للمستخدم بأن الدفع تم استقباله
    await _notificationService.notifyPaymentReceived(memberId, cycleId, amount);

    // التحقق من إمكانية إنشاء سحبات جديدة
    await _withdrawalService.checkAndCreateWithdrawals(cycleId);

    return docRef.id;
  }

  // حساب رقم الدورة الصحيح للدفعة الجديدة
  Future<int> _calculatePaymentRound(String cycleId, String memberId) async {
    try {
      // احصل على جميع الدفعات المعتمدة لهذا العضو في هذه الدورة
      final memberPayments = await _paymentsCollection
          .where('cycleId', isEqualTo: cycleId)
          .where('memberId', isEqualTo: memberId)
          .where('status', whereIn: ['approved', 'verified', 'paid'])
          .get();

      // رقم الدورة = عدد الدفعات السابقة + 1
      return memberPayments.docs.length + 1;
    } catch (e) {
      print('❌ Error calculating payment round: $e');
      return 1; // القيمة الافتراضية
    }
  }

  Future<Payment?> getPayment(String id) async {
    final doc = await _paymentsCollection.doc(id).get();
    if (doc.exists) {
      return Payment.fromFirestore(doc);
    }
    return null;
  }

  Stream<List<Payment>> getPaymentsByCycle(String cycleId) {
    return _paymentsCollection
        .where('cycleId', isEqualTo: cycleId)
        .snapshots()
        .map((snapshot) {
          final payments =
              snapshot.docs.map((doc) => Payment.fromFirestore(doc)).toList();
          // ترتيب محلي (تجنب composite index)
          payments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return payments;
        });
  }

  Stream<List<Payment>> getPaymentsByMember(String memberId) {
    print('🔍 getPaymentsByMember called with memberId: $memberId');
    return _paymentsCollection
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map((snapshot) {
          print('📦 Firestore snapshot received: ${snapshot.docs.length} documents');
          for (var doc in snapshot.docs) {
            print('  - Payment doc: id=${doc.id}, memberId=${doc['memberId']}, status=${doc['status']}');
          }
          final payments =
              snapshot.docs.map((doc) => Payment.fromFirestore(doc)).toList();
          // ترتيب محلي بدلاً من Firestore (تجنب composite index)
          payments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          print('✅ Returning ${payments.length} payments (sorted locally)');
          return payments;
        });
  }

  Stream<List<Payment>> getPendingPayments(String cycleId) {
    return _paymentsCollection
        .where('cycleId', isEqualTo: cycleId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
          final payments =
              snapshot.docs.map((doc) => Payment.fromFirestore(doc)).toList();
          payments.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return payments;
        });
  }

  Future<void> approvePayment(String paymentId, String approvedBy) async {
    try {
      final doc = await _paymentsCollection.doc(paymentId).get();
      final payment = Payment.fromFirestore(doc);

      await _paymentsCollection.doc(paymentId).update({
        'status': 'verified', // تحديث إلى "قيد التحقق"
        'verifiedAt': Timestamp.now(),
        'verifiedBy': approvedBy,
      });

      print('✅ Payment verified: $paymentId');

      // إرسال إشعار للعضو
      await _notificationService.notifyPaymentReceived(
          payment.memberId, payment.cycleId, payment.amount);
    } catch (e) {
      print('❌ Error approving payment: $e');
      rethrow;
    }
  }

  Future<void> markAsPaid(String paymentId) async {
    try {
      await _paymentsCollection.doc(paymentId).update({
        'status': 'paid',
        'paidAt': Timestamp.now(),
      });

      print('✅ Payment marked as paid: $paymentId');
    } catch (e) {
      print('❌ Error marking payment as paid: $e');
      rethrow;
    }
  }

  Future<void> markAsLate(String paymentId) async {
    try {
      final doc = await _paymentsCollection.doc(paymentId).get();
      final payment = Payment.fromFirestore(doc);

      final daysLate = DateTime.now().difference(payment.dueDate!).inDays;

      await _paymentsCollection.doc(paymentId).update({
        'status': 'late',
      });

      print('⏰ Payment marked as late: $paymentId ($daysLate days)');

      // إرسال إشعار تنبيه
      await _notificationService.notifyPaymentLate(
          payment.memberId, payment.cycleId, payment.amount, daysLate);
    } catch (e) {
      print('❌ Error marking payment as late: $e');
      rethrow;
    }
  }

  Future<void> rejectPayment(String paymentId, String reason) async {
    try {
      final doc = await _paymentsCollection.doc(paymentId).get();
      final payment = Payment.fromFirestore(doc);

      int newRetryCount = (payment.retryCount ?? 0) + 1;

      await _paymentsCollection.doc(paymentId).update({
        'status': 'failed',
        'notes': reason,
        'retryCount': newRetryCount,
      });

      print('❌ Payment rejected: $paymentId (attempt $newRetryCount)');

      // إرسال إشعار فشل
      await _notificationService.notifyPaymentFailed(
          payment.memberId, payment.cycleId, paymentId, payment.amount);
    } catch (e) {
      print('❌ Error rejecting payment: $e');
      rethrow;
    }
  }

  Future<void> deletePayment(String paymentId) async {
    await _paymentsCollection.doc(paymentId).delete();
  }

  Future<int> getTotalApprovedPayments(String cycleId) async {
    final snapshot = await _paymentsCollection
        .where('cycleId', isEqualTo: cycleId)
        .where('status', isEqualTo: 'approved')
        .get();
    
    int total = 0;
    for (var doc in snapshot.docs) {
      total += doc['amount'] as int;
    }
    return total;
  }

  // تدفق الدفعات حسب الدورة (مباشرة للـ Admin Dashboard)
  Stream<List<Payment>> getPaymentsByCycleStream(String cycleId) {
    return _paymentsCollection
        .where('cycleId', isEqualTo: cycleId)
        .snapshots()
        .map((snapshot) {
          final payments =
              snapshot.docs.map((doc) => Payment.fromFirestore(doc)).toList();
          payments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return payments;
        });
  }
}
