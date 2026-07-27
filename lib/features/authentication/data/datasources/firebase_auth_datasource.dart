import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../domain/entities/user_entity.dart';

class FirebaseAuthDatasource {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final GoogleSignIn _googleSignIn;

  const FirebaseAuthDatasource({
    required FirebaseAuth auth,
    required FirebaseFirestore db,
    required GoogleSignIn googleSignIn,
  })  : _auth = auth,
        _db = db,
        _googleSignIn = googleSignIn;

  // ── Email Sign In ──────────────────────────────────────────────────
  Future<UserEntity> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final idToken = await credential.user!.getIdToken();
      await SecureStorageService().saveTokens(accessToken: idToken ?? '', refreshToken: idToken ?? '');
      return await _fetchUserProfile(credential.user!);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    } catch (e) {
      throw AuthException('Sign in failed: $e');
    }
  }

  // ── Google Sign In ─────────────────────────────────────────────────
  Future<UserEntity> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw const AuthException('Google sign in cancelled');

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final fbUser = userCredential.user!;

      // Create Firestore profile on first Google login
      final docRef = _db.collection('users').doc(fbUser.uid);
      final doc = await docRef.get();
      if (!doc.exists) {
        await docRef.set({
          'uid': fbUser.uid,
          'email': fbUser.email,
          'displayName': fbUser.displayName ?? 'User',
          'role': 'technician',
          'photoUrl': fbUser.photoURL,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Save Firebase ID token for backend API calls
      final idToken = await fbUser.getIdToken();
      await SecureStorageService().saveTokens(accessToken: idToken ?? '', refreshToken: idToken ?? '');

      return await _fetchUserProfile(fbUser);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  // ── Register ───────────────────────────────────────────────────────
  Future<UserEntity> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String role,
    String? company,
    String? phone,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = credential.user!;

      await fbUser.updateDisplayName(displayName);
      await fbUser.sendEmailVerification();

      // Save profile to Firestore
      await _db.collection('users').doc(fbUser.uid).set({
        'uid': fbUser.uid,
        'email': email.trim(),
        'displayName': displayName,
        'role': role,
        'company': company,
        'phone': phone,
        'createdAt': FieldValue.serverTimestamp(),
        'isActive': true,
      });

      return UserEntity(
        uid: fbUser.uid,
        email: email.trim(),
        displayName: displayName,
        role: role,
        company: company,
        phone: phone,
        createdAt: DateTime.now(),
        isEmailVerified: false,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  // ── Password Reset ─────────────────────────────────────────────────
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  // ── Sign Out ───────────────────────────────────────────────────────
  Future<void> signOut() async {
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
  }

  // ── Auth State Stream ──────────────────────────────────────────────
  Stream<UserEntity?> get authStateChanges => _auth.authStateChanges().asyncMap(
    (fbUser) async {
      if (fbUser == null) return null;
      // Always refresh ID token so backend calls stay authenticated
      final idToken = await fbUser.getIdToken(true);
      await SecureStorageService().saveTokens(accessToken: idToken ?? '', refreshToken: idToken ?? '');
      return await _fetchUserProfile(fbUser);
    },
  );

  // ── Helpers ───────────────────────────────────────────────────────
  Future<UserEntity> _fetchUserProfile(User fbUser) async {
    final doc = await _db.collection('users').doc(fbUser.uid).get();
    if (!doc.exists) {
      return UserEntity(
        uid: fbUser.uid,
        email: fbUser.email ?? '',
        displayName: fbUser.displayName ?? 'User',
        role: 'technician',
        createdAt: DateTime.now(),
        isEmailVerified: fbUser.emailVerified,
      );
    }
    final data = doc.data()!;
    return UserEntity(
      uid: fbUser.uid,
      email: data['email'] ?? fbUser.email ?? '',
      displayName: data['displayName'] ?? fbUser.displayName ?? 'User',
      role: data['role'] ?? 'technician',
      company: data['company'],
      phone: data['phone'],
      photoUrl: data['photoUrl'] ?? fbUser.photoURL,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isEmailVerified: fbUser.emailVerified,
    );
  }

  AuthException _mapFirebaseError(FirebaseAuthException e) {
    final messages = {
      'user-not-found':         'No account found with this email',
      'wrong-password':         'Incorrect password',
      'email-already-in-use':  'Email is already registered',
      'invalid-email':          'Invalid email address',
      'weak-password':          'Password must be at least 6 characters',
      'user-disabled':          'This account has been disabled',
      'too-many-requests':      'Too many attempts. Try again later',
      'network-request-failed': 'Network error. Check your connection',
      'invalid-credential':     'Invalid email or password',
    };
    return AuthException(messages[e.code] ?? 'Authentication failed: ${e.message}');
  }
}