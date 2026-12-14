import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:tracechain/firebase_options.dart';
import 'package:tracechain/auth_service.dart';
import 'package:tracechain/case_service.dart';
import 'package:tracechain/custody_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TraceChain Auth, Profile, Case and Custody integration',
    (tester) async {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      const emulatorHost = '192.168.29.183';

      final auth = FirebaseAuth.instance;
      final firestore = FirebaseFirestore.instance;

      await auth.useAuthEmulator(emulatorHost, 9099);
      firestore.useFirestoreEmulator(emulatorHost, 8080);
      firestore.settings = const Settings(persistenceEnabled: false);

      final authService = AuthService();
      final caseService = CaseService();
      final custodyService = CustodyService();

      final email =
          'integration-${DateTime.now().microsecondsSinceEpoch}@tracechain.test';
      const password = 'TraceChainTest@123';

      String? uid;
      String? caseId;
      const evidenceId = 'integration-test-evidence';

      try {
        // 1. SIGNUP
        final credential = await authService.signup(
          email: email,
          password: password,
        );

        expect(credential.user, isNotNull);
        uid = credential.user!.uid;

        // 2. USER PROFILE
        final profile = await firestore.collection('users').doc(uid).get();

        expect(profile.exists, isTrue);
        expect(profile.data()?['email'], email);
        expect(profile.data()?['appRole'], 'investigator');

        // 3. ROLE CHECK
        expect(await authService.getAppRole(), 'investigator');

        // 4. CASE CREATION
        caseId = await caseService.createCase(
          title: 'Integration Test Case',
          description: 'Automated Phase 5 integration test',
        );

        expect(caseId, isNotEmpty);

        final cases = await caseService.getCases().first.timeout(
          const Duration(seconds: 30),
        );

        expect(cases.any((item) => item.id == caseId), isTrue);

        // 5. CHAIN OF CUSTODY
        await custodyService.addEvent(
          caseId: caseId,
          evidenceId: evidenceId,
          action: 'INTEGRATION_TEST_EVENT',
          details: 'Automated custody integration test',
          sha256Hash: 'integration-test-hash',
        );

        final events = await custodyService
            .getEvents(caseId: caseId, evidenceId: evidenceId)
            .first
            .timeout(const Duration(seconds: 30));

        expect(events.docs, isNotEmpty);
        expect(events.docs.first.data()['action'], 'INTEGRATION_TEST_EVENT');

        // 6. LOGOUT
        await authService.logout();
        expect(auth.currentUser, isNull);

        // 7. LOGIN
        final loginResult = await authService.login(
          email: email,
          password: password,
        );

        expect(loginResult.user?.uid, uid);
        expect(await authService.getAppRole(), 'investigator');

        // All integration checks passed.
        expect(auth.currentUser?.uid, uid);
      } finally {
        // Cleanup ONLY in the local emulator.
        try {
          if (uid != null) {
            if (auth.currentUser == null) {
              try {
                await auth.signInWithEmailAndPassword(
                  email: email,
                  password: password,
                );
              } catch (_) {}
            }

            if (caseId != null) {
              final evidenceRef = firestore
                  .collection('users')
                  .doc(uid)
                  .collection('cases')
                  .doc(caseId)
                  .collection('evidence')
                  .doc(evidenceId);

              final eventDocs = await evidenceRef
                  .collection('custody_events')
                  .get();

              for (final event in eventDocs.docs) {
                await event.reference.delete();
              }

              await evidenceRef.delete();

              await firestore
                  .collection('users')
                  .doc(uid)
                  .collection('cases')
                  .doc(caseId)
                  .delete();
            }

            await firestore.collection('users').doc(uid).delete();

            try {
              await auth.currentUser?.delete();
            } catch (_) {}
          }
        } catch (error) {
          // Preserve the original test failure.
          // Emulator data can be cleared separately if needed.
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
