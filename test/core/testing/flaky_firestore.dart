// Test support: a Firestore wrapper whose reads of chosen paths fail like an
// unavailable backend (fake_cloud_firestore's own exception hooks match by
// reference identity, which production code never reuses).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';

/// Firestore whose reads of [failing] paths throw `unavailable`.
class FlakyFirestore implements FirebaseFirestore {
  FlakyFirestore(this.inner);
  final FakeFirebaseFirestore inner;
  final Set<String> failing = {};

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Col(inner.collection(path), failing);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Never _unavailable(String path) => throw FirebaseException(
    plugin: 'cloud_firestore', code: 'unavailable', message: 'read $path');

// A test double of the SDK's references, like fake_cloud_firestore's own.
// ignore: subtype_of_sealed_class
class _Col implements CollectionReference<Map<String, dynamic>> {
  _Col(this.inner, this.failing);
  final CollectionReference<Map<String, dynamic>> inner;
  final Set<String> failing;

  @override
  String get path => inner.path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      _Doc(inner.doc(id), failing);

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) =>
      failing.contains(path) ? _unavailable(path) : inner.get(options);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

// ignore: subtype_of_sealed_class
class _Doc implements DocumentReference<Map<String, dynamic>> {
  _Doc(this.inner, this.failing);
  final DocumentReference<Map<String, dynamic>> inner;
  final Set<String> failing;

  @override
  String get path => inner.path;

  @override
  String get id => inner.id;

  @override
  CollectionReference<Map<String, dynamic>> collection(String p) =>
      _Col(inner.collection(p), failing);

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? options]) =>
      failing.contains(path) ? _unavailable(path) : inner.get(options);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
