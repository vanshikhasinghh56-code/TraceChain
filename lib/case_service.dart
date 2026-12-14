
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'case_model.dart';

class CaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> createCase({
    required String title,
    required String description,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    final document = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cases')
        .doc();

    final caseNumber =
        'TC-${DateTime.now().millisecondsSinceEpoch}';

    final newCase = CaseModel(
      id: document.id,
      caseNumber: caseNumber,
      title: title.trim(),
      description: description.trim(),
      investigatorId: user.uid,
      status: 'Open',
      createdAt: DateTime.now(),
    );

    await document.set(newCase.toMap());

    return document.id;
  }

  Stream<List<CaseModel>> getCases() {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cases')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return CaseModel.fromMap(doc.id, doc.data());
      }).toList();
    });
  }
}
