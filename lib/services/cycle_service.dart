import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cycle.dart';
import 'withdrawal_service.dart';

class CycleService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _cyclesCollection =>
      _db.collection('cycles');

  Future<String> createDefaultCycle({required String userId}) async {
    print('✅ Creating default cycle for user: $userId');
    final newCycle = Cycle(
      id: '',
      name: 'Mon Premier Cycle',
      description: 'Cycle personnel créé automatiquement',
      targetAmount: 10000,
      contributionAmount: 1000,
      numberOfMembers: 10,
      startDate: DateTime.now(),
      status: 'active',
      createdBy: userId,
      createdAt: DateTime.now(),
      memberIds: [userId],
      isPublic: true,
    );

    final docRef = await _cyclesCollection.add(newCycle.toFirestore());
    print('✔️ Default cycle created with ID: ${docRef.id}');
    return docRef.id;
  }

  Future<String> createCycle({
    required String name,
    required String description,
    required int targetAmount,
    required int contributionAmount,
    required int numberOfMembers,
    required String createdBy,
    bool isPublic = true,
  }) async {
    print('✅ Creating cycle for user: $createdBy');
    final newCycle = Cycle(
      id: '',
      name: name,
      description: description,
      targetAmount: targetAmount,
      contributionAmount: contributionAmount,
      numberOfMembers: numberOfMembers,
      startDate: DateTime.now(),
      status: 'active',
      createdBy: createdBy,
      createdAt: DateTime.now(),
      memberIds: [createdBy],
      isPublic: isPublic,
    );

    print('📝 Cycle memberIds: ${newCycle.memberIds}');
    final docRef = await _cyclesCollection.add(newCycle.toFirestore());
    print('✔️ Cycle created with ID: ${docRef.id}');
    return docRef.id;
  }

  Future<Cycle?> getCycle(String id) async {
    final doc = await _cyclesCollection.doc(id).get();
    if (doc.exists) {
      return Cycle.fromFirestore(doc);
    }
    return null;
  }

  Stream<List<Cycle>> getActiveCycles() {
    return _cyclesCollection
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
          final cycles = snapshot.docs
              .map((doc) => Cycle.fromFirestore(doc))
              .toList();
          // ترتيب محلي بدلاً من Firestore (تجنب مشكلة Composite Index)
          cycles.sort((a, b) => b.startDate.compareTo(a.startDate));
          return cycles;
        });
  }

  Stream<List<Cycle>> getCyclesByUser(String userId) {
    print('🔍 Getting cycles for user: $userId');
    // دون ترتيب أولاً لتجنب مشكلة Composite Index
    return _cyclesCollection
        .where('memberIds', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          print('📊 Snapshot received: ${snapshot.docs.length} cycles');
          final cycles = snapshot.docs.map((doc) {
            print('📦 Cycle: ${doc['name']}, memberIds: ${doc['memberIds']}');
            return Cycle.fromFirestore(doc);
          }).toList();
          // ترتيب محلي بدلاً من Firestore
          cycles.sort((a, b) => b.startDate.compareTo(a.startDate));
          print('✅ Returning ${cycles.length} cycles');
          return cycles;
        });
  }

  // احصل على جميع الدورات المتاحة للانضمام
  Stream<List<Cycle>> getAvailableCycles(String userId) {
    print('🔍 Fetching available cycles for user: $userId');
    return _cyclesCollection
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
          final allCycles = snapshot.docs
              .map((doc) => Cycle.fromFirestore(doc))
              .toList();
          
          // تصفية الدورات العامة التي المستخدم ليس عضواً فيها وليست ممتلئة
          final availableCycles = allCycles.where((cycle) {
            bool isNotMember = !cycle.memberIds.contains(userId);
            bool notFull = cycle.memberIds.length < cycle.numberOfMembers;
            bool active = cycle.status == 'active';
            bool isPublic = cycle.isPublic; // عرض فقط الدورات العامة
            return isNotMember && notFull && active && isPublic;
          }).toList();
          
          availableCycles.sort((a, b) => b.startDate.compareTo(a.startDate));
          print('📊 Found ${availableCycles.length} available cycles');
          return availableCycles;
        });
  }

  // انضم إلى دورة موجودة
  Future<void> joinCycle(String cycleId, String userId) async {
    print('👥 User $userId joining cycle $cycleId');
    
    // التحقق من عدم امتلاء الدورة
    final cycle = await getCycle(cycleId);
    if (cycle == null) {
      throw Exception('الدورة غير موجودة');
    }
    
    if (cycle.memberIds.contains(userId)) {
      throw Exception('أنت بالفعل عضو في هذه الدورة');
    }
    
    if (cycle.memberIds.length >= cycle.numberOfMembers) {
      throw Exception('الدورة ممتلئة');
    }
    
    // إضافة المستخدم إلى الدورة
    await _cyclesCollection.doc(cycleId).update({
      'memberIds': FieldValue.arrayUnion([userId]),
    });

    print('✅ User $userId joined cycle $cycleId successfully');

    // إذا أصبحت الدورة ممتلئة بعد الانضمام => إنشاء جدول السحوبات تلقائياً
    try {
      if (cycle.memberIds.length + 1 >= cycle.numberOfMembers) {
        final withdrawalService = WithdrawalService();
        await withdrawalService.generateWithdrawalSchedule(cycleId);
        print('📅 Withdrawal schedule generated for cycle $cycleId');
      }
    } catch (e) {
      print('⚠️ Failed to generate withdrawal schedule: $e');
    }
  }

  Future<void> updateCycleStatus(String cycleId, String status) async {
    await _cyclesCollection.doc(cycleId).update({
      'status': status,
      if (status == 'completed') 'endDate': Timestamp.now(),
    });
  }

  Future<void> addMemberToCycle(String cycleId, String memberId) async {
    await _cyclesCollection.doc(cycleId).update({
      'memberIds': FieldValue.arrayUnion([memberId]),
    });
  }

  Future<void> removeMemberFromCycle(String cycleId, String memberId) async {
    await _cyclesCollection.doc(cycleId).update({
      'memberIds': FieldValue.arrayRemove([memberId]),
    });
  }

  Future<void> updateCycle(String cycleId, Map<String, dynamic> data) async {
    await _cyclesCollection.doc(cycleId).update(data);
  }

  Future<void> deleteCycle(String cycleId) async {
    await _cyclesCollection.doc(cycleId).delete();
  }
}
