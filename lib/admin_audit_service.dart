
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminAuditRecord {
  final String action;
  final String actor;
  final String actorUid;
  final String caseId;
  final String evidenceId;
  final String title;
  final String details;
  final String sha256Hash;
  final DateTime? timestamp;

  const AdminAuditRecord({
    required this.action,
    required this.actor,
    required this.actorUid,
    required this.caseId,
    required this.evidenceId,
    required this.title,
    required this.details,
    required this.sha256Hash,
    required this.timestamp,
  });
}

class AdminAuditService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AdminAuditService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  Stream<List<AdminAuditRecord>> getAuditRecords() {
    late StreamController<List<AdminAuditRecord>> controller;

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

    void emitRecords() {
      if (controller.isClosed ||
          !usersReady ||
          !casesReady ||
          !evidenceReady ||
          !custodyReady) {
        return;
      }

      final userEmails = <String, String>{};

      for (final doc in usersSnapshot!.docs) {
        final data = doc.data();
        final name = data['displayName']?.toString().trim() ?? '';
        final email = data['email']?.toString().trim() ?? '';

        userEmails[doc.id] = name.isNotEmpty
            ? '$name${email.isNotEmpty ? ' ($email)' : ''}'
            : email.isNotEmpty
                ? email
                : doc.id;
      }

      String actorName(String uid) {
        return userEmails[uid] ?? uid;
      }

      final records = <AdminAuditRecord>[];

      // Case creation records.
      for (final doc in casesSnapshot!.docs) {
        final data = doc.data();
        final caseId = doc.id;
        final actorUid =
            data['investigatorId']?.toString() ?? '';

        records.add(
          AdminAuditRecord(
            action: 'CASE_CREATED',
            actor: actorName(actorUid),
            actorUid: actorUid,
            caseId: caseId,
            evidenceId: '',
            title: data['title']?.toString() ??
                data['caseNumber']?.toString() ??
                'Case created',
            details: data['description']?.toString() ??
                'New case created in TraceChain.',
            sha256Hash: '',
            timestamp: _toDateTime(data['createdAt']),
          ),
        );
      }

      // Evidence upload records.
      for (final doc in evidenceSnapshot!.docs) {
        final data = doc.data();
        final evidenceId = doc.id;
        final caseId = data['caseId']?.toString() ??
            doc.reference.parent.parent?.id ??
            '';

        final actorUid = data['uploadedBy']?.toString() ?? '';

        records.add(
          AdminAuditRecord(
            action: 'EVIDENCE_UPLOADED',
            actor: actorName(actorUid),
            actorUid: actorUid,
            caseId: caseId,
            evidenceId: evidenceId,
            title: data['fileName']?.toString() ??
                'Evidence uploaded',
            details: 'Evidence file uploaded to TraceChain.',
            sha256Hash: data['sha256Hash']?.toString() ?? '',
            timestamp: _toDateTime(data['uploadedAt']),
          ),
        );
      }

      // Custody and integrity verification events.
      // EVIDENCE_UPLOADED is skipped here because it is
      // already represented by the evidence document above.
      for (final doc in custodySnapshot!.docs) {
        final data = doc.data();
        final action =
            data['action']?.toString() ?? 'UNKNOWN_ACTION';

        if (action.toUpperCase() == 'EVIDENCE_UPLOADED') {
          continue;
        }

        final actorUid =
            data['performedBy']?.toString() ?? '';

        final caseId = data['caseId']?.toString() ??
            doc.reference.parent.parent?.parent.parent?.id ??
            '';

        final evidenceId = data['evidenceId']?.toString() ??
            doc.reference.parent.parent?.id ??
            '';

        records.add(
          AdminAuditRecord(
            action: action,
            actor: actorName(actorUid),
            actorUid: actorUid,
            caseId: caseId,
            evidenceId: evidenceId,
            title: action.replaceAll('_', ' '),
            details: data['details']?.toString() ?? '',
            sha256Hash: data['sha256Hash']?.toString() ?? '',
            timestamp: _toDateTime(data['performedAt']),
          ),
        );
      }

      records.sort((a, b) {
        final first = a.timestamp ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final second = b.timestamp ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return second.compareTo(first);
      });

      if (!controller.isClosed) {
        controller.add(records);
      }
    }

    controller = StreamController<List<AdminAuditRecord>>(
      onListen: () {
        final user = _auth.currentUser;

        if (user == null) {
          handleError(StateError('Please login first.'));
          controller.close();
          return;
        }

        Future<void>(() async {
          try {
            // Verify Admin role before starting listeners.
            final profile = await _firestore
                .collection('users')
                .doc(user.uid)
                .get();

            final role = profile.data()?['appRole']
                ?.toString()
                .toLowerCase();

            if (role != 'admin') {
              throw StateError('Admin access required.');
            }

            if (controller.isClosed) return;

            subscriptions.add(
              _firestore.collection('users').snapshots().listen(
                (snapshot) {
                  usersSnapshot = snapshot;
                  usersReady = true;
                  emitRecords();
                },
                onError: handleError,
              ),
            );

            subscriptions.add(
              _firestore.collectionGroup('cases').snapshots().listen(
                (snapshot) {
                  casesSnapshot = snapshot;
                  casesReady = true;
                  emitRecords();
                },
                onError: handleError,
              ),
            );

            subscriptions.add(
              _firestore.collectionGroup('evidence').snapshots().listen(
                (snapshot) {
                  evidenceSnapshot = snapshot;
                  evidenceReady = true;
                  emitRecords();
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
                  emitRecords();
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

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
