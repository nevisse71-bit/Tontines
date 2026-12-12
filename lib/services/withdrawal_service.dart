import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/withdrawal.dart';
import 'cycle_service.dart';
import 'notification_service.dart';

class WithdrawalService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final CycleService _cycleService = CycleService();
  final NotificationService _notificationService = NotificationService();

  CollectionReference<Map<String, dynamic>> get _withdrawalsCollection =>
      _db.collection('withdrawals');

  // إنشاء جدول السحب الآلي (محدثة مع دعم دورات الدفع)
  Future<void> generateWithdrawalSchedule(String cycleId) async {
    try {
      print('📅 Generating withdrawal schedule for cycle: $cycleId');

      // الحصول على الدورة
      final cycle = await _cycleService.getCycle(cycleId);
      if (cycle == null) throw Exception('Cycle not found');

      // استدعاء الدالة لإنشاء السحوبات بناءً على دورات الدفع الفعلية
      await _generateWithdrawalsBasedOnRounds(cycle);

      print('✅ Withdrawal based on payment rounds will be calculated dynamically');
    } catch (e) {
      print('❌ Error generating withdrawal schedule: $e');
      rethrow;
    }
  }

  // حساب السحب المستحق بناءً على دورات الدفع الكاملة
  Future<void> _generateWithdrawalsBasedOnRounds(dynamic cycle) async {
    try {
      final cycleId = cycle.id;
      final memberIds = cycle.memberIds as List<String>;
      final numberOfMembers = memberIds.length;

      print('🔍 Calculating withdrawals for $numberOfMembers members...');

      // حساب أعلى دورة كاملة (حيث دفع جميع الأعضاء)
      final lastCompleteRound = await _getLastCompletePaymentRound(cycleId, numberOfMembers);
      print('📊 Last complete payment round: $lastCompleteRound');

      if (lastCompleteRound == 0) {
        print('⏳ No complete payment rounds yet, skipping withdrawal generation');
        return;
      }

      // لكل دورة مكتملة، إنشاء سحب للعضو المستحق
      for (int round = 1; round <= lastCompleteRound; round++) {
        final beneficiaryIndex = (round - 1) % numberOfMembers;
        final beneficiaryId = memberIds[beneficiaryIndex];

        // التحقق من عدم وجود سحب سابق لهذه الدورة
        final existingWithdrawal = await _withdrawalsCollection
            .where('cycleId', isEqualTo: cycleId)
            .where('beneficiaryId', isEqualTo: beneficiaryId)
            .where('withdrawalOrder', isEqualTo: round)
            .limit(1)
            .get();

        if (existingWithdrawal.docs.isNotEmpty) {
          print('⏭️  Withdrawal for round $round already exists, skipping');
          continue;
        }

        final withdrawal = Withdrawal(
          id: '',
          cycleId: cycleId,
          beneficiaryId: beneficiaryId,
          amount: cycle.targetAmount,
          withdrawalOrder: round,
          status: 'pending',
          scheduledDate: DateTime.now().add(Duration(days: round * 7)),
          conditionsCheck: {
            'hasPaid': true,
            'isNotExcluded': true,
            'isValidOrder': true,
          },
        );

        final docRef = await _withdrawalsCollection.add(withdrawal.toFirestore());
        print('✨ Created withdrawal for round $round: beneficiaryId=$beneficiaryId');
      }

      print('✅ Withdrawals generated for all complete rounds');
    } catch (e) {
      print('❌ Error in _generateWithdrawalsBasedOnRounds: $e');
      rethrow;
    }
  }

  // الموافقة على السحب
  Future<void> approveWithdrawal(
      String withdrawalId, String approverId) async {
    try {
      final doc = await _withdrawalsCollection.doc(withdrawalId).get();
      final withdrawal = Withdrawal.fromFirestore(doc);

      // التحقق من الشروط
      if (!withdrawal.isReadyForWithdrawal) {
        throw Exception(
            'User does not meet withdrawal requirements (must have paid and not be excluded)');
      }

      // إضافة المشرف إلى قائمة الموافقين
      List<String> approvers = [...withdrawal.approversIds, approverId];

      await _withdrawalsCollection.doc(withdrawalId).update({
        'status': 'approved',
        'approversIds': approvers,
      });

      print('✅ Withdrawal $withdrawalId approved');

      // إرسال إشعار
      await _notificationService.createNotification(
        recipientId: withdrawal.beneficiaryId,
        type: 'withdrawal_ready',
        title: '💰 تم الموافقة على السحب',
        message:
            'تم الموافقة على سحبك بقيمة ${withdrawal.amount} يرجى التحقق من حسابك',
        relatedWithdrawalId: withdrawalId,
      );
    } catch (e) {
      print('❌ Error approving withdrawal: $e');
      rethrow;
    }
  }

  // تنفيذ السحب
  Future<void> completeWithdrawal(String withdrawalId) async {
    try {
      final doc = await _withdrawalsCollection.doc(withdrawalId).get();
      final withdrawal = Withdrawal.fromFirestore(doc);

      // هنا يتم التكامل مع Bankily
      // للآن سنحاكي التحويل
      final transactionId = 'TXN_${DateTime.now().millisecondsSinceEpoch}';

      await _withdrawalsCollection.doc(withdrawalId).update({
        'status': 'completed',
        'completedDate': Timestamp.now(),
        'transactionId': transactionId,
      });

      print('✅ Withdrawal completed: $transactionId');

      // إرسال إشعار التأكيد
      await _notificationService.createNotification(
        recipientId: withdrawal.beneficiaryId,
        type: 'withdrawal_ready',
        title: '✅ تم السحب بنجاح',
        message: 'تم تحويل ${withdrawal.amount} إلى حسابك. معرف العملية: $transactionId',
        relatedWithdrawalId: withdrawalId,
      );
    } catch (e) {
      print('❌ Error completing withdrawal: $e');
      rethrow;
    }
  }

  // الحصول على السحوبات بالدورة
  Stream<List<Withdrawal>> getWithdrawalsByCycle(String cycleId) {
    print('🔍 getWithdrawalsByCycle called with cycleId: $cycleId');
    return _withdrawalsCollection
        .where('cycleId', isEqualTo: cycleId)
        .snapshots()
        .map((snapshot) {
          print('📦 Withdrawal snapshot received: ${snapshot.docs.length} withdrawals');
          for (var doc in snapshot.docs) {
            print('  - Withdrawal doc: id=${doc.id}, beneficiaryId=${doc['beneficiaryId']}, order=${doc['withdrawalOrder']}, status=${doc['status']}');
          }
          final withdrawals = snapshot.docs
              .map((doc) => Withdrawal.fromFirestore(doc))
              .toList();
          withdrawals.sort((a, b) => a.withdrawalOrder.compareTo(b.withdrawalOrder));
          print('✅ Returning ${withdrawals.length} withdrawals (sorted locally)');
          return withdrawals;
        });
  }

  // الحصول على السحوبات المعلقة
  Stream<List<Withdrawal>> getPendingWithdrawals(String cycleId) {
    print('🔍 getPendingWithdrawals called with cycleId: $cycleId');
    return _withdrawalsCollection
        .where('cycleId', isEqualTo: cycleId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
          print('📦 Pending withdrawal snapshot received: ${snapshot.docs.length} withdrawals');
          final withdrawals = snapshot.docs
              .map((doc) => Withdrawal.fromFirestore(doc))
              .toList();
          withdrawals.sort((a, b) => a.withdrawalOrder.compareTo(b.withdrawalOrder));
          print('✅ Returning ${withdrawals.length} pending withdrawals (sorted locally)');
          return withdrawals;
        });
  }

  // التحقق من دفع المستخدم
  Future<bool> _hasUserPaid(String memberId, String cycleId) async {
    try {
      final snapshot = await _db
          .collection('payments')
          .where('cycleId', isEqualTo: cycleId)
          .where('memberId', isEqualTo: memberId)
          .where('status', whereIn: ['verified', 'paid', 'approved'])
          .count()
          .get();
      return (snapshot.count ?? 0) > 0;
    } catch (e) {
      print('Error checking payment: $e');
      return false;
    }
  }

  // التحقق من عدم استبعاد المستخدم
  Future<bool> _isNotExcluded(String memberId, String cycleId) async {
    // يمكن إضافة منطق الاستبعاد هنا
    // للآن نعتبر الجميع غير مستبعدين
    return true;
  }

  // حساب أعلى دورة دفع كاملة (حيث دفع جميع الأعضاء)
  Future<int> _getLastCompletePaymentRound(String cycleId, int numberOfMembers) async {
    try {
      // الحصول على جميع الدفعات المعتمدة
      final payments = await _db
          .collection('payments')
          .where('cycleId', isEqualTo: cycleId)
          .where('status', whereIn: ['verified', 'approved', 'paid'])
          .get();

      if (payments.docs.isEmpty) {
        print('📭 No approved payments found');
        return 0;
      }

      // تجميع الدفعات حسب الدورة
      Map<int, Set<String>> paymentsByRound = {};
      for (var doc in payments.docs) {
        int round = doc['roundNumber'] ?? 1;
        String memberId = doc['memberId'] ?? '';
        
        paymentsByRound.putIfAbsent(round, () => {});
        paymentsByRound[round]!.add(memberId);
      }

      print('🔢 Payments by round: ${paymentsByRound.keys.toList()}');

      // العثور على أعلى دورة اكتملت (دفع فيها جميع الأعضاء)
      int lastCompleteRound = 0;
      for (int round = 1; round <= (paymentsByRound.keys.isEmpty ? 0 : paymentsByRound.keys.reduce((a, b) => a > b ? a : b)); round++) {
        if (paymentsByRound.containsKey(round) && paymentsByRound[round]!.length == numberOfMembers) {
          lastCompleteRound = round;
          print('✅ Round $round is complete (${paymentsByRound[round]!.length}/$numberOfMembers members paid)');
        } else {
          print('⏳ Round $round is incomplete (${paymentsByRound[round]?.length ?? 0}/$numberOfMembers members paid)');
        }
      }

      return lastCompleteRound;
    } catch (e) {
      print('❌ Error calculating last complete payment round: $e');
      return 0;
    }
  }

  // استدعاء هذه الدالة عند كل دفعة جديدة للتحقق من إنشاء سحب جديد
  Future<void> checkAndCreateWithdrawals(String cycleId) async {
    try {
      print('🔄 Checking for new possible withdrawals after payment...');
      
      // الحصول على الدورة
      final cycle = await _cycleService.getCycle(cycleId);
      if (cycle == null) {
        print('❌ Cycle not found');
        return;
      }

      // إعادة إنشاء السحوبات بناءً على الدفعات الجديدة
      await _generateWithdrawalsBasedOnRounds(cycle);
    } catch (e) {
      print('❌ Error checking for new withdrawals: $e');
    }
  }

  // إلغاء سحب
  Future<void> cancelWithdrawal(String withdrawalId, String reason) async {
    await _withdrawalsCollection.doc(withdrawalId).update({
      'status': 'cancelled',
      'notes': reason,
    });
    print('🚫 Withdrawal cancelled: $withdrawalId');
  }
}
