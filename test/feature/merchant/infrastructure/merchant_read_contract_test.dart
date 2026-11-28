// W05 — read contract of the real FirestoreMerchantRepository that update-only
// doubles no longer pretend to provide. Defensive cases: the audited
// production call sites already pass unique ids.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/merchant_failure.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/firestore_merchant_repository.dart';
import 'package:mocktail/mocktail.dart';

class _Fs extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
class _Col extends Mock implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _Doc extends Mock implements DocumentReference<Map<String, dynamic>> {}

Map<String, dynamic> _merchant(String name) => {
      'owner_uid': 'u-$name',
      'name': name,
      'email': 'a@b.fr',
      'phone': '',
      'city': 'Belfort',
      'status': 'active',
    };

void main() {
  group('W05 FirestoreMerchantRepository read contract', () {
    late FakeFirebaseFirestore db;
    late FirestoreMerchantRepository repo;
    setUp(() {
      db = FakeFirebaseFirestore();
      repo = FirestoreMerchantRepository(firestore: db);
    });

    test('W05-C12 getMerchantsByIds [B, A, B, missing] → [B, A]', () async {
      await db.collection('merchants').doc('A').set(_merchant('A'));
      await db.collection('merchants').doc('B').set(_merchant('B'));
      final r = await repo.getMerchantsByIds(['B', 'A', 'B', 'missing']);
      expect(r.fold((f) => fail(f.message), (l) => [for (final m in l) m.id]),
          ['B', 'A']);
    });

    test('W05-C13 order is kept across the 10-id whereIn chunks', () async {
      final ids = [for (var i = 11; i >= 0; i--) 'm$i'];
      for (final id in ids) {
        await db.collection('merchants').doc(id).set(_merchant(id));
      }
      final r = await repo.getMerchantsByIds(ids);
      expect(r.fold((f) => fail(f.message), (l) => [for (final m in l) m.id]),
          ids);
    });

    test('W05-C14 empty input → empty list without a query', () async {
      final r = await repo.getMerchantsByIds(const []);
      expect(r.fold((f) => fail(f.message), (l) => l), isEmpty);
    });

    test('W05-C15 getMerchantById: missing document → Right(null)', () async {
      final r = await repo.getMerchantById('nope');
      expect(r.isRight, isTrue);
      expect(r.fold((_) => 'failure', (m) => m), isNull);
    });
  });

  test('W05-C16 getMerchantById: read failure → Left, not "missing"', () async {
    final fs = _Fs();
    final col = _Col();
    final doc = _Doc();
    when(() => fs.collection('merchants')).thenReturn(col);
    when(() => col.doc('m1')).thenReturn(doc);
    when(() => doc.get()).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'));
    final r = await FirestoreMerchantRepository(firestore: fs).getMerchantById('m1');
    expect(r.isLeft, isTrue);
    expect(r.fold((f) => f, (_) => null), isA<MerchantFailure>());
  });
}
