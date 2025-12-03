import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;

  /// Google Sign-In (v7) + Firebase
  static Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // En web forzamos siempre el selector de cuentas
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile')
          ..setCustomParameters(<String, String>{
            'prompt': 'select_account',
          });
        final cred = await _auth.signInWithPopup(provider);
        await _saveUser(cred.user!);
        return cred;
      } else {
        final gsi = GoogleSignIn.instance;

        try {
          await gsi.signOut();
        } catch (_) {}
        try {
          await gsi.disconnect();
        } catch (_) {}

        // En v7 siempre usamos authenticate()
        final account = await gsi.authenticate();
        if (account == null) {
          throw Exception('Inicio cancelado por el usuario');
        }

        final tokens = await account.authentication;
        final idToken = tokens.idToken;
        if (idToken == null || idToken.isEmpty) {
          throw Exception('Google devolvió idToken nulo');
        }

        final credential = GoogleAuthProvider.credential(idToken: idToken);
        final userCred = await _auth.signInWithCredential(credential);
        await _saveUser(userCred.user!);
        return userCred;
      }
    } catch (e) {
      debugPrint('Error en Google Sign-In: $e');
      rethrow;
    }
  }

  static Future<void> signOut() async {
    // Firebase
    await _auth.signOut();


    try {
      final gsi = GoogleSignIn.instance;
      await gsi.signOut();
      await gsi.disconnect();
    } catch (_) {}
  }

  static Future<void> _saveUser(User user) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    await ref.set({
      'uid': user.uid,
      'email': user.email,
      'name': user.displayName,
      'photoUrl': user.photoURL,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
