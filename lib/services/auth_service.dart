import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';

/// Wraps FirebaseAuth + the two social providers behind one simple API.
/// Screens never talk to FirebaseAuth/GoogleSignIn/FacebookAuth directly.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _googleSignInInitialized = false;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// google_sign_in v7+ requires an explicit, one-time initialize() call
  /// on the singleton before authenticate() can be used.
  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) return;
    await GoogleSignIn.instance.initialize(
      // If you have a web/serverClientId from Google Cloud Console, pass it
      // here as serverClientId: '...'. Not required for basic mobile sign-in.
    );
    _googleSignInInitialized = true;
  }

  Future<UserCredential> signInWithGoogle() async {
    await _ensureGoogleSignInInitialized();

    try {
      // v7: signIn() -> authenticate(); throws GoogleSignInException on
      // cancel instead of returning null.
      final googleUser = await GoogleSignIn.instance.authenticate();

      // v7: authentication is now a synchronous getter, and only exposes
      // an idToken (accessToken moved to a separate authorization step
      // that isn't needed for plain Firebase sign-in).
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      return await _auth.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      throw FirebaseAuthException(
        code: 'sign-in-cancelled',
        message: 'Google sign-in was cancelled or failed: ${e.code.name}',
      );
    }
  }

  Future<UserCredential> signInWithFacebook() async {
    final result = await FacebookAuth.instance.login(
      permissions: ['email', 'public_profile'],
    );

    if (result.status != LoginStatus.success) {
      throw FirebaseAuthException(
        code: 'sign-in-cancelled',
        message: 'Facebook sign-in was cancelled or failed: ${result.status}',
      );
    }

    final accessToken = result.accessToken!;
    final credential = FacebookAuthProvider.credential(accessToken.tokenString);

    return _auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    await Future.wait([
      _auth.signOut(),
      GoogleSignIn.instance.signOut(),
      FacebookAuth.instance.logOut(),
    ]);
  }
}