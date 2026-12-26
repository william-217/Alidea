import 'package:firebase_auth/firebase_auth.dart';

/// Everyone starts as an anonymous user, so the library works at once.
/// "Create account" links an e-mail and password to that same user, so
/// nothing is lost. "Log in" switches to an existing account.
class AuthService {
  AuthService([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  User? get user => _auth.currentUser;
  bool get isAnonymous => _auth.currentUser?.isAnonymous ?? true;

  Future<void> ensureSignedIn() async {
    if (_auth.currentUser == null) await _auth.signInAnonymously();
  }

  Future<void> createAccount(String email, String password) async {
    final current = _auth.currentUser;
    final credential = EmailAuthProvider.credential(email: email.trim(), password: password);
    if (current != null && current.isAnonymous) {
      await current.linkWithCredential(credential);
    } else {
      await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    }
  }

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signOut() async {
    await _auth.signOut();
    await _auth.signInAnonymously();
  }

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> reauthenticate(String password) async {
    final u = _auth.currentUser;
    if (u == null || u.email == null) return;
    await u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: password));
  }

  Future<void> deleteUser() async {
    await _auth.currentUser?.delete();
  }

  /// Plain-language message for an auth error.
  static String message(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'That e-mail address does not look right.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'E-mail or password is not correct.';
        case 'email-already-in-use':
        case 'credential-already-in-use':
          return 'There is already an account with this e-mail. Try logging in.';
        case 'weak-password':
          return 'Choose a password with at least 6 characters.';
        case 'network-request-failed':
          return 'No connection. Check your internet and try again.';
        case 'requires-recent-login':
          return 'For safety, log in again and then repeat this.';
        case 'too-many-requests':
          return 'Too many attempts. Wait a moment and try again.';
        case 'operation-not-allowed':
          return 'This sign-in method is not turned on in Firebase yet.';
      }
      return error.message ?? 'Something went wrong. Try again.';
    }
    return 'Something went wrong. Try again.';
  }
}
