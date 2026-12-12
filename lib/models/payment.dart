import 'package:cloud_firestore/cloud_firestore.dart';

class Payment {
  final String id;
  final String cycleId;
  final String memberId;
  final int amount;
  // حالات جديدة: 'pending' (قيد الانتظار), 'verified' (قيد التحقق), 'paid' (مدفوع), 'late' (متأخر), 'failed' (فشل)
  final String status;
  final String? receiptUrl;
  final String? notes;
  final DateTime createdAt;
  final DateTime? verifiedAt;
  final DateTime? paidAt;
  final DateTime? dueDate;
  final String? verifiedBy;
  final int? retryCount;
  final int roundNumber; // رقم دورة الدفع (1، 2، 3، إلخ)

  Payment({
    required this.id,
    required this.cycleId,
    required this.memberId,
    required this.amount,
    required this.status,
    this.receiptUrl,
    this.notes,
    required this.createdAt,
    this.verifiedAt,
    this.paidAt,
    this.dueDate,
    this.verifiedBy,
    this.retryCount = 0,
    this.roundNumber = 1,
  });

  factory Payment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Payment(
      id: doc.id,
      cycleId: data['cycleId'] ?? '',
      memberId: data['memberId'] ?? '',
      amount: data['amount'] ?? 0,
      status: data['status'] ?? 'pending',
      receiptUrl: data['receiptUrl'],
      notes: data['notes'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      verifiedAt: (data['verifiedAt'] as Timestamp?)?.toDate(),
      paidAt: (data['paidAt'] as Timestamp?)?.toDate(),
      dueDate: (data['dueDate'] as Timestamp?)?.toDate(),
      verifiedBy: data['verifiedBy'],
      retryCount: data['retryCount'] ?? 0,
      roundNumber: data['roundNumber'] ?? 1,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'cycleId': cycleId,
      'memberId': memberId,
      'amount': amount,
      'status': status,
      'receiptUrl': receiptUrl,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'paidAt': paidAt != null ? Timestamp.fromDate(paidAt!) : null,
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'verifiedBy': verifiedBy,
      'retryCount': retryCount ?? 0,
      'roundNumber': roundNumber,
    };
  }

  Payment copyWith({
    String? id,
    String? cycleId,
    String? memberId,
    int? amount,
    String? status,
    String? receiptUrl,
    String? notes,
    DateTime? createdAt,
    DateTime? verifiedAt,
    DateTime? paidAt,
    DateTime? dueDate,
    String? verifiedBy,
    int? retryCount,
    int? roundNumber,
  }) {
    return Payment(
      id: id ?? this.id,
      cycleId: cycleId ?? this.cycleId,
      memberId: memberId ?? this.memberId,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      receiptUrl: receiptUrl ?? this.receiptUrl,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      paidAt: paidAt ?? this.paidAt,
      dueDate: dueDate ?? this.dueDate,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      retryCount: retryCount ?? this.retryCount,
      roundNumber: roundNumber ?? this.roundNumber,
    );
  }
}
