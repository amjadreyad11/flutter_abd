import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserProvider extends ChangeNotifier {
  Map<String, dynamic>? _userData;
  Map<String, dynamic>? get userData => _userData;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<String> favoriteIds = [];

  String? get uid => _userData?['uid'];

  Future<void> fetchUserData(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    if (doc.exists) {
      _userData = doc.data();
      _userData!['uid'] = doc.id;
      favoriteIds = List<String>.from(_userData?['favorites'] ?? []);
      notifyListeners();
    }
  }

  bool isFavorite(String targetUid) => favoriteIds.contains(targetUid);

  Future<void> toggleFavorite(String targetUid) async {
    if (uid == null) return;
    final docRef = _firestore.collection('users').doc(uid);

    if (isFavorite(targetUid)) {
      favoriteIds.remove(targetUid);
      await docRef.update({'favorites': FieldValue.arrayRemove([targetUid])});
    } else {
      favoriteIds.add(targetUid);
      await docRef.update({'favorites': FieldValue.arrayUnion([targetUid])});
    }
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> getFavoriteUsers([List<String>? ids]) async {
    final targetIds = ids ?? favoriteIds;
    if (targetIds.isEmpty) return [];
    final snapshot = await _firestore
        .collection('users')
        .where(FieldPath.documentId, whereIn: targetIds)
        .get();
    return snapshot.docs.map((d) {
      final data = d.data();
      data['uid'] = d.id;
      return data;
    }).toList();
  }

  Stream<List<String>> favoriteStream() {
    if (uid == null) return const Stream.empty();
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) {
      final data = doc.data() ?? {};
      return List<String>.from(data['favorites'] ?? []);
    });
  }

  void clearData() {
    _userData?.clear();
    favoriteIds.clear();
    notifyListeners();
  }
}
