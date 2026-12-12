import 'package:cloud_firestore/cloud_firestore.dart';

class Vote {
  final String id;
  final String cycleId;
  final String topic;
  final String description;
  final List<String> options;
  final Map<String, int> votes; // option -> count
  final List<String> voters; // list of member IDs who voted
  final String status; // 'active', 'closed'
  final DateTime startDate;
  final DateTime? endDate;
  final String createdBy;
  final DateTime createdAt;
  final String? winningOption; // الخيار الفائز
  final int votingThreshold; // الحد الأدنى للموافقة (مثل 51%)
  final bool isEmergencyVote; // هل هذا تصويت مستعجل
  final String result; // النتيجة: 'pending', 'approved', 'rejected'

  Vote({
    required this.id,
    required this.cycleId,
    required this.topic,
    required this.description,
    required this.options,
    required this.votes,
    required this.voters,
    required this.status,
    required this.startDate,
    this.endDate,
    required this.createdBy,
    required this.createdAt,
    this.winningOption,
    this.votingThreshold = 51,
    this.isEmergencyVote = false,
    this.result = 'pending',
  });

  factory Vote.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Vote(
      id: doc.id,
      cycleId: data['cycleId'] ?? '',
      topic: data['topic'] ?? '',
      description: data['description'] ?? '',
      options: List<String>.from(data['options'] ?? []),
      votes: Map<String, int>.from(data['votes'] ?? {}),
      voters: List<String>.from(data['voters'] ?? []),
      status: data['status'] ?? 'active',
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate(),
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      winningOption: data['winningOption'],
      votingThreshold: data['votingThreshold'] ?? 51,
      isEmergencyVote: data['isEmergencyVote'] ?? false,
      result: data['result'] ?? 'pending',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'cycleId': cycleId,
      'topic': topic,
      'description': description,
      'options': options,
      'votes': votes,
      'voters': voters,
      'status': status,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'winningOption': winningOption,
      'votingThreshold': votingThreshold,
      'isEmergencyVote': isEmergencyVote,
      'result': result,
    };
  }

  Vote copyWith({
    String? id,
    String? cycleId,
    String? topic,
    String? description,
    List<String>? options,
    Map<String, int>? votes,
    List<String>? voters,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    String? createdBy,
    DateTime? createdAt,
    String? winningOption,
    int? votingThreshold,
    bool? isEmergencyVote,
    String? result,
  }) {
    return Vote(
      id: id ?? this.id,
      cycleId: cycleId ?? this.cycleId,
      topic: topic ?? this.topic,
      description: description ?? this.description,
      options: options ?? this.options,
      votes: votes ?? this.votes,
      voters: voters ?? this.voters,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      winningOption: winningOption ?? this.winningOption,
      votingThreshold: votingThreshold ?? this.votingThreshold,
      isEmergencyVote: isEmergencyVote ?? this.isEmergencyVote,
      result: result ?? this.result,
    );
  }

  // حساب نسبة التصويت
  double getVotePercentage(String option) {
    int totalVotes = votes.values.fold(0, (sum, count) => sum + count);
    if (totalVotes == 0) return 0;
    return (votes[option] ?? 0) / totalVotes * 100;
  }

  // التحقق من تحقق الحد الأدنى للموافقة
  bool isApproved() {
    int totalVotes = votes.values.fold(0, (sum, count) => sum + count);
    if (totalVotes == 0) return false;
    
    for (var count in votes.values) {
      if ((count / totalVotes * 100) >= votingThreshold) return true;
    }
    return false;
  }
}
