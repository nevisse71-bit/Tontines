import 'package:cloud_firestore/cloud_firestore.dart';

class Withdrawal {
  final String id;
  final String cycleId;
  final String beneficiaryId;
  final int amount;
  final int withdrawalOrder; // ترتيب السحب (1، 2، 3، إلخ)
  final String status; // 'pending', 'approved', 'completed', 'cancelled'
  final DateTime scheduledDate;
  final DateTime? completedDate;
  final String? transactionId; // معرف التحويل من Bankily
  final String? notes;
  final List<String> approversIds; // قائمة المشرفين الذين وافقوا
  final Map<String, dynamic> conditionsCheck; // التحقق من الشروط

  Withdrawal({
    required this.id,
    required this.cycleId,
    required this.beneficiaryId,
    required this.amount,
    required this.withdrawalOrder,
    required this.status,
    required this.scheduledDate,
    this.completedDate,
    this.transactionId,
    this.notes,
    this.approversIds = const [],
    this.conditionsCheck = const {},
  });

  factory Withdrawal.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Withdrawal(
      id: doc.id,
      cycleId: data['cycleId'] ?? '',
      beneficiaryId: data['beneficiaryId'] ?? '',
      amount: data['amount'] ?? 0,
      withdrawalOrder: data['withdrawalOrder'] ?? 0,
      status: data['status'] ?? 'pending',
      scheduledDate: (data['scheduledDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      completedDate: (data['completedDate'] as Timestamp?)?.toDate(),
      transactionId: data['transactionId'],
      notes: data['notes'],
      approversIds: List<String>.from(data['approversIds'] ?? []),
      conditionsCheck: data['conditionsCheck'] ?? {},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'cycleId': cycleId,
      'beneficiaryId': beneficiaryId,
      'amount': amount,
      'withdrawalOrder': withdrawalOrder,
      'status': status,
      'scheduledDate': Timestamp.fromDate(scheduledDate),
      'completedDate': completedDate != null ? Timestamp.fromDate(completedDate!) : null,
      'transactionId': transactionId,
      'notes': notes,
      'approversIds': approversIds,
      'conditionsCheck': conditionsCheck,
    };
  }

  Withdrawal copyWith({
    String? id,
    String? cycleId,
    String? beneficiaryId,
    int? amount,
    int? withdrawalOrder,
    String? status,
    DateTime? scheduledDate,
    DateTime? completedDate,
    String? transactionId,
    String? notes,
    List<String>? approversIds,
    Map<String, dynamic>? conditionsCheck,
  }) {
    return Withdrawal(
      id: id ?? this.id,
      cycleId: cycleId ?? this.cycleId,
      beneficiaryId: beneficiaryId ?? this.beneficiaryId,
      amount: amount ?? this.amount,
      withdrawalOrder: withdrawalOrder ?? this.withdrawalOrder,
      status: status ?? this.status,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      completedDate: completedDate ?? this.completedDate,
      transactionId: transactionId ?? this.transactionId,
      notes: notes ?? this.notes,
      approversIds: approversIds ?? this.approversIds,
      conditionsCheck: conditionsCheck ?? this.conditionsCheck,
    );
  }

  bool get isReadyForWithdrawal {
    return conditionsCheck['hasPaid'] == true &&
        conditionsCheck['isNotExcluded'] == true &&
        conditionsCheck['isValidOrder'] == true;
  }
}
