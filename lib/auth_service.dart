
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<UserCredential> signup({
    required String email,
    required String password,
  }) async {
    final credential =
        await _firebaseAuth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user != null) {
      await _createUserProfile(
        user,
        appRole: 'investigator',
      );
    }

    return credential;
  }

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final credential =
        await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user != null) {
      await ensureUserProfile(user);
    }

    return credential;
  }

  Future<void> _createUserProfile(
    User user, {
    required String appRole,
  }) async {
    await _firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'email': user.email ?? '',
      'appRole': appRole,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> ensureUserProfile(User user) async {
    final userRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await userRef.get();

    if (!snapshot.exists) {
      // Only a trusted Firebase Admin SDK claim can
      // create the initial Admin profile.
      final tokenResult = await user.getIdTokenResult(true);
      final claims = tokenResult.claims ?? {};

      final role = claims['appRole'] == 'admin'
          ? 'admin'
          : 'investigator';

      await _createUserProfile(
        user,
        appRole: role,
      );
    }
  }

  Future<String> getAppRole() async {
    final user = _firebaseAuth.currentUser;

    if (user == null) {
      return 'investigator';
    }

    // Trust only the Firebase Admin SDK custom claim.
    final tokenResult = await user.getIdTokenResult(true);
    final claims = tokenResult.claims ?? {};

    return claims['appRole'] == 'admin'
        ? 'admin'
        : 'investigator';
  }

  Future<void> logout() async {
    await _firebaseAuth.signOut();
  }

  Stream<User?> get authStateChanges {
    return _firebaseAuth.authStateChanges();
  }

  User? get currentUser {
    return _firebaseAuth.currentUser;
  }
}
