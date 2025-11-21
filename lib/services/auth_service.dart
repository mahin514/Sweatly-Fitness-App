import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService._();
  static final instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Inscription e-mail/mot de passe.
  /// - Crée le compte dans Firebase Authentication.
  /// - Renvoie l'utilisateur s'il est créé.
  /// - Lève des messages lisibles pour les cas courants (doublon e-mail, etc.)
  Future<User?> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return cred.user;
    } on FirebaseAuthException catch (e) {
      final code = e.code.toLowerCase();
      if (code == 'email-already-in-use') {
        throw 'Un compte existe déjà avec cet e-mail.';
      } else if (code == 'invalid-email') {
        throw 'Adresse e-mail invalide.';
      } else if (code == 'weak-password') {
        throw 'Mot de passe trop faible (minimum 6 caractères).';
      } else {
        throw e.message ?? 'Erreur d’authentification.';
      }
    } catch (_) {
      throw 'Erreur inattendue. Réessaie.';
    }
  }

  Future<User?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user;
  }

  Future<void> signOut() => _auth.signOut();
}
