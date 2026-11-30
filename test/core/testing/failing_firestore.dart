// Test support: a Firestore where every read and write fails `unavailable`
// (collections, collection groups, queries, documents, listeners, batches,
// transactions) — for « the backend is down » sweeps.
// ignore_for_file: subtype_of_sealed_class
import 'package:cloud_firestore/cloud_firestore.dart';

FirebaseException _err(String p) => FirebaseException(
    plugin: 'cloud_firestore', code: 'unavailable', message: 'down: $p');

class FailingFirestore implements FirebaseFirestore {
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) => _Q(path);
  @override
  Query<Map<String, dynamic>> collectionGroup(String id) => _Q('**/$id');
  @override
  DocumentReference<Map<String, dynamic>> doc(String path) => _D(path);
  @override
  Future<T> runTransaction<T>(TransactionHandler<T> h,
          {Duration timeout = const Duration(seconds: 30), int maxAttempts = 5}) =>
      Future<T>.error(_err('transaction'));
  @override
  WriteBatch batch() => _B();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _B implements WriteBatch {
  @override
  Future<void> commit() => Future<void>.error(_err('batch'));
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Q implements CollectionReference<Map<String, dynamic>> {
  _Q(this.path);
  @override
  final String path;
  @override
  String get id => path.split('/').last;
  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) => _D('$path/${id ?? 'auto'}');
  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? o]) => Future.error(_err(path));
  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots(
          {bool includeMetadataChanges = false, ListenSource source = ListenSource.defaultSource}) =>
      Stream.error(_err(path));
  @override
  Future<DocumentReference<Map<String, dynamic>>> add(Map<String, dynamic> d) => Future.error(_err(path));
  @override
  dynamic noSuchMethod(Invocation i) {
    // where / orderBy / limit / startAfter… keep failing.
    final n = i.memberName.toString();
    if (n.contains('where') || n.contains('orderBy') || n.contains('limit') ||
        n.contains('start') || n.contains('end')) {
      return this;
    }
    return super.noSuchMethod(i);
  }
}

class _D implements DocumentReference<Map<String, dynamic>> {
  _D(this.path);
  @override
  final String path;
  @override
  String get id => path.split('/').last;
  @override
  CollectionReference<Map<String, dynamic>> collection(String p) => _Q('$path/$p');
  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? o]) => Future.error(_err(path));
  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> snapshots(
          {bool includeMetadataChanges = false, ListenSource source = ListenSource.defaultSource}) =>
      Stream.error(_err(path));
  @override
  Future<void> set(Map<String, dynamic> d, [SetOptions? o]) => Future.error(_err(path));
  @override
  Future<void> update(Map<Object, Object?> d) => Future.error(_err(path));
  @override
  Future<void> delete() => Future.error(_err(path));
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
