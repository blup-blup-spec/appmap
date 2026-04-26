import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ---- User Management ----
  Stream<List<Map<String, dynamic>>> getPendingUsers() {
    return _firestore
        .collection('users')
        .where('approved', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  Stream<List<Map<String, dynamic>>> getAllUsers() {
    return _firestore
        .collection('users')
        .snapshots()
        .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  Future<void> approveUser(String uid) async {
    await _firestore.collection('users').doc(uid).update({'approved': true});
  }

  Future<void> rejectUser(String uid) async {
    await _firestore.collection('users').doc(uid).delete();
  }

  // ---- Flowchart History ----
  Future<void> saveFlowchart(String userId, Map<String, dynamic> flowchartData) async {
    await _firestore.collection('users').doc(userId).collection('flowcharts').add({
      ...flowchartData,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> getFlowcharts(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('flowcharts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }
}
