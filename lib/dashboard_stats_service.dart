import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Live dashboard totals derived from evidence documents and custody events.
class VerificationCounts {
  final int total;
  final int verified;
  final int pending;
  final int failed;

  const VerificationCounts({
    required this.total,
    required this.verified,
    required this.pending,
    required this.failed,
  });
}

class DashboardStatsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _requireUserId({String? userId}) {
    final requestedUserId = userId?.trim();

    if (requestedUserId != null && requestedUserId.isNotEmpty) {
      return requestedUserId;
    }

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User is not logged in.');
    }

    return user.uid;
  }

  Stream<int> getTotalCasesCount({String? userId}) {
    final targetUid = _requireUserId(userId: userId);

    return _firestore
        .collection('users')
        .doc(targetUid)
        .collection('cases')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Kept for existing screens that still use this stream.
  /// For the live dashboard, getVerificationCounts().total is more accurate.
  Stream<int> getEvidenceCount({String? userId}) {
    final targetUid = _requireUserId(userId: userId);

    return _firestore
        .collection('users')
        .doc(targetUid)
        .collection('cases')
        .snapshots()
        .asyncMap((casesSnapshot) async {
          var total = 0;

          for (final caseDoc in casesSnapshot.docs) {
            final evidenceSnapshot = await caseDoc.reference
                .collection('evidence')
                .get();
            total += evidenceSnapshot.docs.length;
          }

          return total;
        });
  }

  /// Tracks evidence and its custody events in real time.
  ///
  /// Latest verification event determines status:
  /// INTEGRITY_VERIFIED => verified
  /// INTEGRITY_FAILED   => failed
  /// No verification event => pending
  Stream<VerificationCounts> getVerificationCounts({String? userId}) {
    final targetUid = _requireUserId(userId: userId);

    final casesRef = _firestore
        .collection('users')
        .doc(targetUid)
        .collection('cases');

    late final StreamController<VerificationCounts> controller;

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? casesSubscription;

    final evidenceSubscriptions =
        <String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>{};

    final eventSubscriptions =
        <String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>{};

    final evidenceIdsByCase = <String, Set<String>>{};
    final statusByEvidence = <String, String>{};

    void emitCounts() {
      if (controller.isClosed) return;

      var verified = 0;
      var pending = 0;
      var failed = 0;

      for (final status in statusByEvidence.values) {
        switch (status) {
          case 'verified':
            verified++;
            break;
          case 'failed':
            failed++;
            break;
          default:
            pending++;
        }
      }

      controller.add(
        VerificationCounts(
          total: statusByEvidence.length,
          verified: verified,
          pending: pending,
          failed: failed,
        ),
      );
    }

    String eventKey(String caseId, String evidenceId) => '$caseId/$evidenceId';

    void listenToEvidenceEvents({
      required String caseId,
      required String evidenceId,
      required DocumentReference<Map<String, dynamic>> evidenceRef,
    }) {
      final key = eventKey(caseId, evidenceId);
      if (eventSubscriptions.containsKey(key)) return;

      // New evidence starts as pending until a verification event is recorded.
      statusByEvidence.putIfAbsent(key, () => 'pending');
      emitCounts();

      eventSubscriptions[key] = evidenceRef
          .collection('custody_events')
          .orderBy('performedAt', descending: true)
          .snapshots()
          .listen(
            (eventsSnapshot) {
              var status = 'pending';

              for (final eventDoc in eventsSnapshot.docs) {
                final action = eventDoc.data()['action'];

                if (action == 'INTEGRITY_VERIFIED') {
                  status = 'verified';
                  break;
                }

                if (action == 'INTEGRITY_FAILED') {
                  status = 'failed';
                  break;
                }
              }

              statusByEvidence[key] = status;
              emitCounts();
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            },
          );
    }

    void listenToCaseEvidence(
      QueryDocumentSnapshot<Map<String, dynamic>> caseDoc,
    ) {
      final caseId = caseDoc.id;
      if (evidenceSubscriptions.containsKey(caseId)) return;

      evidenceIdsByCase[caseId] = <String>{};

      evidenceSubscriptions[caseId] = caseDoc.reference
          .collection('evidence')
          .snapshots()
          .listen(
            (evidenceSnapshot) {
              final currentIds = evidenceSnapshot.docs
                  .map((doc) => doc.id)
                  .toSet();
              final previousIds = evidenceIdsByCase[caseId] ?? <String>{};

              // Remove listeners and counts for evidence that no longer exists.
              for (final removedId in previousIds.difference(currentIds)) {
                final key = eventKey(caseId, removedId);
                eventSubscriptions.remove(key)?.cancel();
                statusByEvidence.remove(key);
              }

              evidenceIdsByCase[caseId] = currentIds;

              for (final evidenceDoc in evidenceSnapshot.docs) {
                listenToEvidenceEvents(
                  caseId: caseId,
                  evidenceId: evidenceDoc.id,
                  evidenceRef: evidenceDoc.reference,
                );
              }

              emitCounts();
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            },
          );
    }

    controller = StreamController<VerificationCounts>(
      onListen: () {
        // Keep this subscription so it can be cancelled with the stream.
        casesSubscription = casesRef.snapshots().listen(
          (casesSnapshot) {
            final currentCaseIds = casesSnapshot.docs
                .map((doc) => doc.id)
                .toSet();

            // Clean up cases that were removed.
            final existingCaseIds = evidenceSubscriptions.keys.toSet();
            for (final removedCaseId in existingCaseIds.difference(
              currentCaseIds,
            )) {
              evidenceSubscriptions.remove(removedCaseId)?.cancel();

              final evidenceIds =
                  evidenceIdsByCase.remove(removedCaseId) ?? <String>{};

              for (final evidenceId in evidenceIds) {
                final key = eventKey(removedCaseId, evidenceId);
                eventSubscriptions.remove(key)?.cancel();
                statusByEvidence.remove(key);
              }
            }

            for (final caseDoc in casesSnapshot.docs) {
              listenToCaseEvidence(caseDoc);
            }

            emitCounts();
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          },
        );
      },
      onCancel: () async {
        await casesSubscription?.cancel();

        for (final subscription in evidenceSubscriptions.values) {
          await subscription.cancel();
        }

        for (final subscription in eventSubscriptions.values) {
          await subscription.cancel();
        }

        evidenceSubscriptions.clear();
        eventSubscriptions.clear();
        evidenceIdsByCase.clear();
        statusByEvidence.clear();
      },
    );

    return controller.stream;
  }
}
