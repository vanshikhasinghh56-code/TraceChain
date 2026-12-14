

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CustodyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Add a new Chain of Custody event.
  Future<void> addEvent({
    required String caseId,
    required String evidenceId,
    required String action,
    required String details,
    String? sha256Hash,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    final eventsRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cases')
        .doc(caseId)
        .collection('evidence')
        .doc(evidenceId)
        .collection('custody_events');

    await eventsRef.add({
      'caseId': caseId,
      'evidenceId': evidenceId,
      'action': action,
      'details': details,
      'sha256Hash': sha256Hash,
      'performedBy': user.uid,
      'performedAt': FieldValue.serverTimestamp(),
    });
  }

  // Get Chain of Custody events.
  Stream<QuerySnapshot<Map<String, dynamic>>> getEvents({
    required String caseId,
    required String evidenceId,
  }) {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cases')
        .doc(caseId)
        .collection('evidence')
        .doc(evidenceId)
        .collection('custody_events')
        .orderBy('performedAt', descending: true)
        .snapshots();
  }
}
