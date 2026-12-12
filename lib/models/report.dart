import 'package:cloud_firestore/cloud_firestore.dart';

class Report {
  final String id;
  final String cycleId;
  final int totalContributions;
  final int totalMembers;
  final int pendingPayments;
  final int approvedPayments;
  final double completionPercentage;
  final DateTime generatedAt;
  final String generatedBy;

  Report({
    required this.id,
    required this.cycleId,
    required this.totalContributions,
    required this.totalMembers,
    required this.pendingPayments,
    required this.approvedPayments,
    required this.completionPercentage,
    required this.generatedAt,
    required this.generatedBy,
  });

  factory Report.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Report(
      id: doc.id,
      cycleId: data['cycleId'] ?? '',
      totalContributions: data['totalContributions'] ?? 0,
      totalMembers: data['totalMembers'] ?? 0,
      pendingPayments: data['pendingPayments'] ?? 0,
      approvedPayments: data['approvedPayments'] ?? 0,
      completionPercentage: (data['completionPercentage'] ?? 0).toDouble(),
      generatedAt: (data['generatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      generatedBy: data['generatedBy'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'cycleId': cycleId,
      'totalContributions': totalContributions,
      'totalMembers': totalMembers,
      'pendingPayments': pendingPayments,
      'approvedPayments': approvedPayments,
      'completionPercentage': completionPercentage,
      'generatedAt': Timestamp.fromDate(generatedAt),
      'generatedBy': generatedBy,
    };
  }

  Report copyWith({
    String? id,
    String? cycleId,
    int? totalContributions,
    int? totalMembers,
    int? pendingPayments,
    int? approvedPayments,
    double? completionPercentage,
    DateTime? generatedAt,
    String? generatedBy,
  }) {
    return Report(
      id: id ?? this.id,
      cycleId: cycleId ?? this.cycleId,
      totalContributions: totalContributions ?? this.totalContributions,
      totalMembers: totalMembers ?? this.totalMembers,
      pendingPayments: pendingPayments ?? this.pendingPayments,
      approvedPayments: approvedPayments ?? this.approvedPayments,
      completionPercentage: completionPercentage ?? this.completionPercentage,
      generatedAt: generatedAt ?? this.generatedAt,
      generatedBy: generatedBy ?? this.generatedBy,
    );
  }
}
