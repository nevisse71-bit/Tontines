import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/member.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _membersCollection =>
      _db.collection('members');

  Future<Member?> getMember(String id) async {
    final doc = await _membersCollection.doc(id).get();
    if (doc.exists) {
      return Member.fromFirestore(doc);
    }
    return null;
  }

  Future<Member?> getMemberByEmail(String email) async {
    final query = await _membersCollection
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    
    if (query.docs.isNotEmpty) {
      return Member.fromFirestore(query.docs.first);
    }
    return null;
  }

  Future<Member> createOrUpdateMember({
    required String id,
    required String email,
    String? displayName,
  }) async {
    final existingMember = await getMember(id);
    
    if (existingMember != null) {
      if (displayName != null && displayName != existingMember.displayName) {
        await _membersCollection.doc(id).update({
          'displayName': displayName,
        });
        return existingMember.copyWith(displayName: displayName);
      }
      return existingMember;
    }

    final newMember = Member(
      id: id,
      email: email,
      displayName: displayName ?? '',
      role: 'user',
      createdAt: DateTime.now(),
      isActive: true,
    );

    await _membersCollection.doc(id).set(newMember.toFirestore());
    return newMember;
  }

  Future<void> updateMemberName(String id, String displayName) async {
    await _membersCollection.doc(id).update({
      'displayName': displayName,
    });
  }

  Future<List<Member>> getAllMembers() async {
    final snapshot = await _membersCollection
        .where('isActive', isEqualTo: true)
        .orderBy('displayName')
        .get();
    
    return snapshot.docs.map((doc) => Member.fromFirestore(doc)).toList();
  }

  Stream<List<Member>> streamMembers() {
    return _membersCollection
        .where('isActive', isEqualTo: true)
        .orderBy('displayName')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Member.fromFirestore(doc)).toList());
  }
}
