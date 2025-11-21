import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ThemeController {
  ThemeController._();
  static final instance = ThemeController._();

  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);

  CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseFirestore.instance.collection('users');

  DocumentReference<Map<String, dynamic>>? _prefsDoc(String uid) {
    // users/{uid}/meta/prefs
    return _users.doc(uid).collection('meta').doc('prefs');
  }

  /// Appelé à chaque changement d’utilisateur (login/logout)
  Future<void> initForCurrentUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      themeMode.value = ThemeMode.light;
      return;
    }
    final doc = await _prefsDoc(uid)!.get();
    final data = doc.data() ?? {};
    final t = (data['theme'] as String?) ?? 'light';
    themeMode.value = (t == 'dark') ? ThemeMode.dark : ThemeMode.light;
  }

  /// Toggle + sauvegarde Firestore
  Future<void> toggleDark(bool value) async {
    themeMode.value = value ? ThemeMode.dark : ThemeMode.light;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await _prefsDoc(uid)!.set(
        {'theme': value ? 'dark' : 'light'},
        SetOptions(merge: true),
      );
    }
  }
}
