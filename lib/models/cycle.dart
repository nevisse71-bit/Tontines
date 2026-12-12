import 'package:cloud_firestore/cloud_firestore.dart';

class Cycle {
  final String id;
  final String name;
  final String description;
  final int targetAmount;
  final int contributionAmount;
  final int numberOfMembers;
  final DateTime startDate;
  final DateTime? endDate;
  final String status; // 'active', 'completed', 'paused'
  final String createdBy;
  final DateTime createdAt;
  final List<String> memberIds;
  final bool isPublic; // true => appears in "Disponibles" for others

  Cycle({
    required this.id,
    required this.name,
    required this.description,
    required this.targetAmount,
    required this.contributionAmount,
    required this.numberOfMembers,
    required this.startDate,
    this.endDate,
    required this.status,
    required this.createdBy,
    required this.createdAt,
    required this.memberIds,
    this.isPublic = true,
  });

  factory Cycle.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Cycle(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      targetAmount: data['targetAmount'] ?? 0,
      contributionAmount: data['contributionAmount'] ?? 0,
      numberOfMembers: data['numberOfMembers'] ?? 0,
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate(),
      status: data['status'] ?? 'active',
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      memberIds: List<String>.from(data['memberIds'] ?? []),
      isPublic: data['isPublic'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'targetAmount': targetAmount,
      'contributionAmount': contributionAmount,
      'numberOfMembers': numberOfMembers,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'status': status,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'memberIds': memberIds,
    };
  }

  Cycle copyWith({
    String? id,
    String? name,
    String? description,
    int? targetAmount,
    int? contributionAmount,
    int? numberOfMembers,
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    String? createdBy,
    DateTime? createdAt,
    List<String>? memberIds,
    bool? isPublic,
  }) {
    return Cycle(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      targetAmount: targetAmount ?? this.targetAmount,
      contributionAmount: contributionAmount ?? this.contributionAmount,
      numberOfMembers: numberOfMembers ?? this.numberOfMembers,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      memberIds: memberIds ?? this.memberIds,
      isPublic: isPublic ?? this.isPublic,
    );
  }
}
