import 'package:firebase_auth/firebase_auth.dart';

/// A login problem with a message that is ready to show to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
}

/// Login, signup and logout with Firebase.
///
/// Firebase keeps the user logged in on the phone, also without internet.
class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Gives the current user, and null after logout.
  Stream<User?> get userChanges => _auth.authStateChanges();

  Future<void> login(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  Future<void> signUp(String email, String password) => _guard(
    () =>
        _auth.createUserWithEmailAndPassword(email: email, password: password),
  );

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  Future<void> logout() => _guard(_auth.signOut);

  /// Changes Firebase error codes into simple sentences.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action().timeout(const Duration(seconds: 20));
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageFor(e.code));
    } catch (_) {
      throw const AuthFailure('Something went wrong. Please try again.');
    }
  }

  static String messageFor(String code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Wrong email or password.',
    'invalid-email' => 'This email address is not valid.',
    'email-already-in-use' => 'An account with this email already exists.',
    'weak-password' => 'Please choose a stronger password.',
    'user-disabled' => 'This account has been disabled.',
    'too-many-requests' => 'Too many tries. Please wait and try again.',
    'network-request-failed' => 'No internet connection.',
    'operation-not-allowed' ||
    'configuration-not-found' => 'Email login is not turned on in Firebase.',
    _ => 'Something went wrong. Please try again.',
  };
}
