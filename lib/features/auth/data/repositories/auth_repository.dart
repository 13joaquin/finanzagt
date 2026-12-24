import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthFailure implements Exception {
  final String message;

  const AuthFailure(this.message);

  @override
  String toString() => message;
}

class AuthRepository {
  final FirebaseAuth _auth;
  Future<void>? _googleInitialization;

  AuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.userChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInAnonymously() async {
    try {
      return await _auth.signInAnonymously();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await result.user?.sendEmailVerification();

      return result;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  Future<UserCredential> signInWithGoogle() async {
    try {
      final credential = await _googleCredential();

      return await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  Future<UserCredential> linkAnonymousWithEmail({
    required String email,
    required String password,
  }) async {
    final user = _requireAnonymousUser();

    try {
      final result = await user.linkWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );

      await result.user?.sendEmailVerification();

      return result;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  Future<UserCredential> linkAnonymousWithGoogle() async {
    final user = _requireAnonymousUser();

    try {
      final credential = await _googleCredential();

      return await user.linkWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw const AuthFailure('No hay una cuenta con correo para verificar.');
    }

    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  Future<bool> reloadAndCheckEmailVerification() async {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      return false;
    }

    try {
      await user.reload();

      return _auth.currentUser?.emailVerified ?? false;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    }
  }

  User _requireAnonymousUser() {
    final user = _auth.currentUser;

    if (user == null || !user.isAnonymous) {
      throw const AuthFailure(
        'Solo una sesión de invitado puede vincular una cuenta.',
      );
    }

    return user;
  }

  Future<OAuthCredential> _googleCredential() async {
    try {
      await (_googleInitialization ??= GoogleSignIn.instance.initialize());

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AuthFailure(
          'Google Sign-In no está disponible en esta plataforma.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate();

      final authentication = account.authentication;
      final idToken = authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure('No se pudo obtener la credencial de Google.');
      }

      return GoogleAuthProvider.credential(idToken: idToken);
    } on GoogleSignInException {
      throw const AuthFailure('No se pudo completar el inicio con Google.');
    }
  }

  String _mapFirebaseError(FirebaseAuthException error) {
    switch (error.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos.';

      case 'email-already-in-use':
        return 'Este correo ya está registrado.';

      case 'invalid-email':
        return 'Ingresa un correo electrónico válido.';

      case 'weak-password':
        return 'La contraseña debe tener al menos 6 caracteres.';

      case 'too-many-requests':
        return 'Demasiados intentos. Intenta nuevamente más tarde.';

      case 'user-disabled':
        return 'Esta cuenta ha sido deshabilitada.';

      case 'network-request-failed':
        return 'No hay conexión. Verifica tu red e intenta nuevamente.';

      case 'credential-already-in-use':
        return 'Esta credencial ya está vinculada a otra cuenta.';

      case 'operation-not-allowed':
        return 'Este método de acceso no está habilitado.';

      case 'provider-already-linked':
        return 'Este método de acceso ya está vinculado a la cuenta.';

      default:
        return 'No se pudo completar la operación. Intenta nuevamente.';
    }
  }
}
