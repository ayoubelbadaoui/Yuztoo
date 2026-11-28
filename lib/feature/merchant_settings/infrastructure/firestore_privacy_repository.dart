import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/repositories/privacy_repository.dart';

/// Same documents and payloads the privacy screen used to write directly.
class FirestorePrivacyRepository implements PrivacyRepository {
  FirestorePrivacyRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<bool> readAnalyticsConsent(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    final raw = doc.data()?['analyticsConsent'];
    return raw is bool ? raw : false;
  }

  @override
  Future<void> saveAnalyticsConsent(String uid, {required bool value}) =>
      _firestore
          .collection('users')
          .doc(uid)
          .set({'analyticsConsent': value}, SetOptions(merge: true));

  @override
  Future<void> requestDataExport({required String uid, String? email}) =>
      _firestore.collection('data_export_requests').doc(uid).set({
        'uid': uid,
        'email': email ?? '',
        'requestedAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });
}
