
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminAnalyticsData {
  final int totalInvestigators;
  final int totalCases;
  final int totalEvidence;
  final int verified;
  final int failed;
  final int pending;

  const AdminAnalyticsData({
    required this.totalInvestigators,
    required this.totalCases,
    required this.totalEvidence,
    required this.verified,
    required this.failed,
    required this.pending,
  });
}

class AdminAnalyticsService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AdminAnalyticsService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  Stream<AdminAnalyticsData> getAnalytics() {
    late StreamController<AdminAnalyticsData> controller;

    final subscriptions =
        <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];

    QuerySnapshot<Map<String, dynamic>>? usersSnapshot;
    QuerySnapshot<Map<String, dynamic>>? casesSnapshot;
    QuerySnapshot<Map<String, dynamic>>? evidenceSnapshot;
    QuerySnapshot<Map<String, dynamic>>? custodySnapshot;

    bool usersReady = false;
    bool casesReady = false;
    bool evidenceReady = false;
    bool custodyReady = false;

    void handleError(Object error, [StackTrace? stackTrace]) {
      if (!controller.isClosed) {
        controller.addError(error, stackTrace);
      }
    }

    void emitAnalytics() {
      if (controller.isClosed ||
          !usersReady ||
          !casesReady ||
          !evidenceReady ||
          !custodyReady) {
        return;
      }

      final investigators = usersSnapshot!.docs.where((doc) {
        final role =
            doc.data()['appRole']?.toString().toLowerCase() ?? '';
        return role == 'investigator';
      }).length;

      final evidenceDocs = evidenceSnapshot!.docs;

      // Latest integrity verification event for each evidence file.
      final latestVerification = <String, Map<String, dynamic>>{};

      for (final eventDoc in custodySnapshot!.docs) {
        final data = eventDoc.data();
        final action = data['action']?.toString().toUpperCase() ?? '';

        if (action != 'INTEGRITY_VERIFIED' &&
            action != 'INTEGRITY_FAILED') {
          continue;
        }

        final evidencePath = eventDoc.reference.parent.parent?.path;

        if (evidencePath == null) continue;

        final timestamp = _timestampMillis(data['performedAt']);
        final existing = latestVerification[evidencePath];

        final existingTimestamp = existing == null
            ? -1
            : _timestampMillis(existing['performedAt']);

        if (existing == null || timestamp >= existingTimestamp) {
          latestVerification[evidencePath] = data;
        }
      }

      int verified = 0;
      int failed = 0;
      int pending = 0;

      for (final evidenceDoc in evidenceDocs) {
        final result = latestVerification[evidenceDoc.reference.path];
        final action = result?['action']?.toString().toUpperCase();

        if (action == 'INTEGRITY_VERIFIED') {
          verified++;
        } else if (action == 'INTEGRITY_FAILED') {
          failed++;
        } else {
          pending++;
        }
      }

      if (!controller.isClosed) {
        controller.add(
          AdminAnalyticsData(
            totalInvestigators: investigators,
            totalCases: casesSnapshot!.docs.length,
            totalEvidence: evidenceDocs.length,
            verified: verified,
            failed: failed,
            pending: pending,
          ),
        );
      }
    }

    controller = StreamController<AdminAnalyticsData>(
      onListen: () {
        final user = _auth.currentUser;

        if (user == null) {
          handleError(StateError('Please login first.'));
          controller.close();
          return;
        }

        Future<void>(() async {
          try {
            // Verify Admin role before starting analytics listeners.
            final profile = await _firestore
                .collection('users')
                .doc(user.uid)
                .get();

            final role =
                profile.data()?['appRole']?.toString().toLowerCase();

            if (role != 'admin') {
              throw StateError('Admin access required.');
            }

            if (controller.isClosed) return;

            subscriptions.add(
              _firestore.collection('users').snapshots().listen(
                (snapshot) {
                  usersSnapshot = snapshot;
                  usersReady = true;
                  emitAnalytics();
                },
                onError: handleError,
              ),
            );

            subscriptions.add(
              _firestore.collectionGroup('cases').snapshots().listen(
                (snapshot) {
                  casesSnapshot = snapshot;
                  casesReady = true;
                  emitAnalytics();
                },
                onError: handleError,
              ),
            );

            subscriptions.add(
              _firestore.collectionGroup('evidence').snapshots().listen(
                (snapshot) {
                  evidenceSnapshot = snapshot;
                  evidenceReady = true;
                  emitAnalytics();
                },
                onError: handleError,
              ),
            );

            subscriptions.add(
              _firestore
                  .collectionGroup('custody_events')
                  .snapshots()
                  .listen(
                (snapshot) {
                  custodySnapshot = snapshot;
                  custodyReady = true;
                  emitAnalytics();
                },
                onError: handleError,
              ),
            );
          } catch (error, stackTrace) {
            handleError(error, stackTrace);
          }
        });
      },
      onCancel: () async {
        await Future.wait(
          subscriptions.map((subscription) => subscription.cancel()),
        );
      },
    );

    return controller.stream;
  }

  static int _timestampMillis(dynamic value) {
    if (value is Timestamp) {
      return value.millisecondsSinceEpoch;
    }

    if (value is DateTime) {
      return value.millisecondsSinceEpoch;
    }

    if (value is int) {
      return value;
    }

    return 0;
  }
}
