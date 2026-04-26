import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Login failed';
    } catch (e) {
      return 'Login failed: $e';
    }
  }

  Future<String?> register(String name, String email, String rollNumber, String password) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      await cred.user?.updateDisplayName(name);

      // Admin email gets auto-approved
      final isAdminEmail = email.toLowerCase() == 'rziaur196@gmail.com';

      // Create user doc in Firestore with approval status
      await _firestore.collection('users').doc(cred.user!.uid).set({
        'name': name,
        'email': email,
        'rollNumber': rollNumber,
        'approved': isAdminEmail,
        'isAdmin': isAdminEmail,
        'createdAt': FieldValue.serverTimestamp(),
      });

      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Registration failed';
    } catch (e) {
      return 'Registration failed: $e';
    }
  }

  Future<Map<String, dynamic>?> getUserData() async {
    try {
      if (currentUser == null) return null;
      final doc = await _firestore.collection('users').doc(currentUser!.uid).get();
      return doc.data();
    } catch (e) {
      return null;
    }
  }

  Future<bool> isApproved() async {
    try {
      final data = await getUserData();
      return data?['approved'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isAdmin() async {
    try {
      final data = await getUserData();
      return data?['isAdmin'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }
}
