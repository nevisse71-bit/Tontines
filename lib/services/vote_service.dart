import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/vote.dart';

class VoteService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _votesCollection =>
      _db.collection('votes');

  Future<String> createVote({
    required String cycleId,
    required String topic,
    required String description,
    required List<String> options,
    required String createdBy,
  }) async {
    print('📝 Creating vote: topic=$topic, cycleId=$cycleId, createdBy=$createdBy');
    final Map<String, int> initialVotes = {};
    for (var option in options) {
      initialVotes[option] = 0;
    }

    final newVote = Vote(
      id: '',
      cycleId: cycleId,
      topic: topic,
      description: description,
      options: options,
      votes: initialVotes,
      voters: [],
      status: 'active',
      startDate: DateTime.now(),
      createdBy: createdBy,
      createdAt: DateTime.now(),
    );

    final docRef = await _votesCollection.add(newVote.toFirestore());
    print('✅ Vote created with id: ${docRef.id}');
    return docRef.id;
  }

  Future<Vote?> getVote(String id) async {
    final doc = await _votesCollection.doc(id).get();
    if (doc.exists) {
      return Vote.fromFirestore(doc);
    }
    return null;
  }

  Stream<List<Vote>> getvotesByCycle(String cycleId) {
    print('🗳️ getvotesByCycle called with cycleId: $cycleId');
    return _votesCollection
        .where('cycleId', isEqualTo: cycleId)
        .snapshots()
        .map((snapshot) {
          print('📦 Vote snapshot received: ${snapshot.docs.length} votes');
          for (var doc in snapshot.docs) {
            print('  - Vote doc: id=${doc.id}, cycleId=${doc['cycleId']}, status=${doc['status']}');
          }
          final votes =
              snapshot.docs.map((doc) => Vote.fromFirestore(doc)).toList();
          votes.sort((a, b) => b.startDate.compareTo(a.startDate));
          print('✅ Returning ${votes.length} votes (sorted locally)');
          return votes;
        });
  }

  Stream<List<Vote>> getActiveVotes(String cycleId) {
    print('🗳️ getActiveVotes called with cycleId: $cycleId');
    return _votesCollection
        .where('cycleId', isEqualTo: cycleId)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
          print('📦 Active votes snapshot received: ${snapshot.docs.length} votes');
          final votes =
              snapshot.docs.map((doc) => Vote.fromFirestore(doc)).toList();
          votes.sort((a, b) => b.startDate.compareTo(a.startDate));
          print('✅ Returning ${votes.length} active votes (sorted locally)');
          return votes;
        });
  }

  Future<void> castVote(
    String voteId,
    String option,
    String memberId,
  ) async {
    final voteDoc = await _votesCollection.doc(voteId).get();
    if (!voteDoc.exists) return;

    final vote = Vote.fromFirestore(voteDoc);

    // Check if member already voted
    if (vote.voters.contains(memberId)) {
      throw Exception('Vous avez deja vote');
    }

    // Update vote count
    final updatedVotes = vote.votes;
    updatedVotes[option] = (updatedVotes[option] ?? 0) + 1;

    await _votesCollection.doc(voteId).update({
      'votes': updatedVotes,
      'voters': FieldValue.arrayUnion([memberId]),
    });
  }

  Future<void> closeVote(String voteId) async {
    await _votesCollection.doc(voteId).update({
      'status': 'closed',
      'endDate': Timestamp.now(),
    });
  }

  Future<void> deleteVote(String voteId) async {
    await _votesCollection.doc(voteId).delete();
  }

  Future<String> getWinningOption(String voteId) async {
    final vote = await getVote(voteId);
    if (vote == null) return '';

    String winningOption = '';
    int maxVotes = 0;

    for (var entry in vote.votes.entries) {
      if (entry.value > maxVotes) {
        maxVotes = entry.value;
        winningOption = entry.key;
      }
    }

    return winningOption;
  }

  // تدفق الأصوات حسب الدورة (مباشرة للـ Admin Dashboard)
  Stream<List<Vote>> getVotesByCycleStream(String cycleId) {
    return _votesCollection
        .where('cycleId', isEqualTo: cycleId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Vote.fromFirestore(doc))
            .toList());
  }
}
