import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DashboardActivity {
  final String id;
  final String type;
  final String title;
  final String description;
  final String caseId;
  final String? evidenceId;
  final DateTime date;

  const DashboardActivity({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.caseId,
    this.evidenceId,
    required this.date,
  });
}

class DashboardActivityService {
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

  Stream<List<DashboardActivity>> getRecentActivities({
    int limit = 10,
    String? userId,
  }) {
    final targetUid = _requireUserId(userId: userId);

    final casesRef = _firestore
        .collection('users')
        .doc(targetUid)
        .collection('cases');

    late StreamController<List<DashboardActivity>> controller;

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? casesSubscription;

    final evidenceSubscriptions =
        <String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>{};

    final eventSubscriptions =
        <String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>{};

    final evidenceIdsByCase = <String, Set<String>>{};

    final activities = <String, DashboardActivity>{};

    final caseTitles = <String, String>{};

    final evidenceNames = <String, String>{};

    String evidenceKey(String caseId, String evidenceId) =>
        '$caseId/$evidenceId';

    DateTime? readDate(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      }

      if (value is DateTime) {
        return value;
      }

      return null;
    }

    void emitActivities() {
      if (controller.isClosed) return;

      final result = activities.values.toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      controller.add(result.take(limit).toList());
    }

    void listenToEvidenceEvents({
      required String caseId,
      required String evidenceId,
      required DocumentReference<Map<String, dynamic>> evidenceRef,
    }) {
      final key = evidenceKey(caseId, evidenceId);

      if (eventSubscriptions.containsKey(key)) return;

      eventSubscriptions[key] = evidenceRef
          .collection('custody_events')
          .snapshots()
          .listen(
            (snapshot) {
              final currentEventIds = <String>{};

              for (final eventDoc in snapshot.docs) {
                final data = eventDoc.data();
                final action = data['action']?.toString() ?? '';

                if (action != 'INTEGRITY_VERIFIED' &&
                    action != 'INTEGRITY_FAILED') {
                  continue;
                }

                currentEventIds.add(eventDoc.id);

                final date = readDate(data['performedAt']);

                if (date == null) continue;

                final isVerified = action == 'INTEGRITY_VERIFIED';

                final activityId = 'event:$caseId:$evidenceId:${eventDoc.id}';

                activities[activityId] = DashboardActivity(
                  id: activityId,
                  type: isVerified ? 'verified' : 'failed',
                  title: isVerified ? 'Integrity Verified' : 'Integrity Failed',
                  description:
                      '${evidenceNames[key] ?? 'Evidence file'} • '
                      '${caseTitles[caseId] ?? 'Case'}',
                  caseId: caseId,
                  evidenceId: evidenceId,
                  date: date,
                );
              }

              // Remove verification activities deleted from Firestore.
              activities.removeWhere((id, activity) {
                if (!id.startsWith('event:$caseId:$evidenceId:')) {
                  return false;
                }

                final eventId = id.substring(
                  'event:$caseId:$evidenceId:'.length,
                );

                return !currentEventIds.contains(eventId);
              });

              emitActivities();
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
      final caseData = caseDoc.data();

      caseTitles[caseId] = caseData['title']?.toString() ?? 'Untitled Case';

      if (!evidenceSubscriptions.containsKey(caseId)) {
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

                for (final removedId in previousIds.difference(currentIds)) {
                  final key = evidenceKey(caseId, removedId);

                  eventSubscriptions.remove(key)?.cancel();
                  evidenceNames.remove(key);

                  activities.remove('upload:$caseId:$removedId');

                  activities.removeWhere(
                    (id, activity) =>
                        id.startsWith('event:$caseId:$removedId:'),
                  );
                }

                evidenceIdsByCase[caseId] = currentIds;

                for (final evidenceDoc in evidenceSnapshot.docs) {
                  final evidenceId = evidenceDoc.id;
                  final data = evidenceDoc.data();
                  final key = evidenceKey(caseId, evidenceId);

                  final fileName =
                      data['fileName']?.toString() ?? 'Evidence file';

                  evidenceNames[key] = fileName;

                  final uploadedAt = readDate(data['uploadedAt']);

                  if (uploadedAt != null) {
                    final activityId = 'upload:$caseId:$evidenceId';

                    activities[activityId] = DashboardActivity(
                      id: activityId,
                      type: 'uploaded',
                      title: 'Evidence Uploaded',
                      description:
                          '$fileName • ${caseTitles[caseId] ?? 'Case'}',
                      caseId: caseId,
                      evidenceId: evidenceId,
                      date: uploadedAt,
                    );
                  }

                  listenToEvidenceEvents(
                    caseId: caseId,
                    evidenceId: evidenceId,
                    evidenceRef: evidenceDoc.reference,
                  );
                }

                emitActivities();
              },
              onError: (Object error, StackTrace stackTrace) {
                if (!controller.isClosed) {
                  controller.addError(error, stackTrace);
                }
              },
            );
      }
    }

    controller = StreamController<List<DashboardActivity>>(
      onListen: () {
        casesSubscription = casesRef.snapshots().listen(
          (casesSnapshot) {
            final currentCaseIds = casesSnapshot.docs
                .map((doc) => doc.id)
                .toSet();

            final existingCaseIds = evidenceSubscriptions.keys.toSet();

            for (final removedCaseId in existingCaseIds.difference(
              currentCaseIds,
            )) {
              evidenceSubscriptions.remove(removedCaseId)?.cancel();

              final evidenceIds =
                  evidenceIdsByCase.remove(removedCaseId) ?? <String>{};

              for (final evidenceId in evidenceIds) {
                final key = evidenceKey(removedCaseId, evidenceId);

                eventSubscriptions.remove(key)?.cancel();
                evidenceNames.remove(key);
              }

              activities.removeWhere(
                (id, activity) => activity.caseId == removedCaseId,
              );

              caseTitles.remove(removedCaseId);
            }

            for (final caseDoc in casesSnapshot.docs) {
              final caseId = caseDoc.id;
              final data = caseDoc.data();

              final title = data['title']?.toString() ?? 'Untitled Case';

              caseTitles[caseId] = title;

              final createdAt = readDate(data['createdAt']);

              if (createdAt != null) {
                final activityId = 'case:$caseId';

                activities[activityId] = DashboardActivity(
                  id: activityId,
                  type: 'case',
                  title: 'Case Created',
                  description: '$title • ${data['caseNumber'] ?? caseId}',
                  caseId: caseId,
                  date: createdAt,
                );
              }

              listenToCaseEvidence(caseDoc);
            }

            emitActivities();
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
        activities.clear();
        caseTitles.clear();
        evidenceNames.clear();
      },
    );

    return controller.stream;
  }
}
