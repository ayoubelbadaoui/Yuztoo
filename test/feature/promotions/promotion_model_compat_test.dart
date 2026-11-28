// W04 — Promotion model compatibility: copyWith clear vs keep, list
// snapshot, equality, and what the repository actually persists.
//
// Every assertion here uses APIs that exist both on the old hand-written
// model and on the Freezed model, so the same file runs before and after.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/storage/domain/repositories/storage_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/entities/promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/infrastructure/dto/promotion_dto.dart';
import 'package:flutter_yuztoo/feature/promotions/infrastructure/firestore_promotion_repository.dart';

class _NoStorage implements StorageRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Promotion _full() => Promotion(
      id: 'p1',
      merchantId: 'm1',
      title: 'Croissant offert',
      subtitle: 'Sub',
      dateFrom: DateTime(2026, 1, 1),
      dateTo: DateTime(2026, 12, 31),
      selectedClientType: ClientType.payant,
      isOnline: true,
      imagePath: '/tmp/pick.jpg',
      imageUrl: 'https://cdn/x.jpg',
      viewCount: 7,
      targetSegments: const ['vip'],
      diffusionZone: PromotionZone.ville,
      targetScope: 'ville',
      targetZoneLabel: 'Paris 11e',
      estimatedReach: 250,
    );

/// Nullable fields, how to clear each one, and how to read it back.
final _nullableFields = <String, (Promotion Function(Promotion), Object? Function(Promotion))>{
  'imagePath': ((p) => p.copyWith(imagePath: null), (p) => p.imagePath),
  'imageUrl': ((p) => p.copyWith(imageUrl: null), (p) => p.imageUrl),
  'diffusionZone': ((p) => p.copyWith(diffusionZone: null), (p) => p.diffusionZone),
  'targetScope': ((p) => p.copyWith(targetScope: null), (p) => p.targetScope),
  'targetZoneLabel': ((p) => p.copyWith(targetZoneLabel: null), (p) => p.targetZoneLabel),
};

FirestorePromotionRepository _repo(FakeFirebaseFirestore fs) =>
    FirestorePromotionRepository(firestore: fs, storageRepository: _NoStorage());

void main() {
  group('W04 Promotion.copyWith — omitted vs intentionally cleared', () {
    for (final entry in _nullableFields.entries) {
      final name = entry.key;
      final (clear, read) = entry.value;

      test('W04-D1 [$name] explicit null clears the field', () {
        expect(read(clear(_full())), isNull);
      });

      test('W04-D1-control [$name] omitted keeps the field', () {
        final before = read(_full());
        expect(read(_full().copyWith(isOnline: false)), before);
      });
    }

    test('W04-C0 copyWith of a non-null value replaces it', () {
      final p = _full().copyWith(imageUrl: 'https://cdn/y.jpg', viewCount: 9);
      expect(p.imageUrl, 'https://cdn/y.jpg');
      expect(p.viewCount, 9);
      expect(p.title, 'Croissant offert');
    });
  });

  group('W04 Promotion.targetSegments snapshot', () {
    test('W04-D2 mutating the caller-owned list does not change the promotion',
        () {
      final segments = <String>['vip'];
      final p = Promotion(
        id: 'p1',
        merchantId: 'm1',
        title: 't',
        subtitle: 's',
        dateFrom: DateTime(2026),
        dateTo: DateTime(2027),
        selectedClientType: ClientType.premium,
        isOnline: true,
        targetSegments: segments,
      );
      segments.add('habitue');
      expect(p.targetSegments, ['vip']);
    });

    test('W04-D2b the promotion list cannot be mutated through the getter', () {
      final p = _full();
      expect(() => p.targetSegments.add('habitue'), throwsUnsupportedError);
      expect(p.targetSegments, ['vip']);
    });

    test('W04-C1 constructor defaults', () {
      final p = Promotion(
        id: 'p1',
        merchantId: 'm1',
        title: 't',
        subtitle: 's',
        dateFrom: DateTime(2026),
        dateTo: DateTime(2027),
        selectedClientType: ClientType.gratuit,
        isOnline: false,
      );
      expect(p.viewCount, 0);
      expect(p.estimatedReach, 0);
      expect(p.targetSegments, isEmpty);
      expect([p.imagePath, p.imageUrl, p.diffusionZone, p.targetScope, p.targetZoneLabel],
          everyElement(isNull));
    });
  });

  group('W04 Promotion equality (characterization)', () {
    test('W04-C2 identity equality: equal fields are not ==, same instance is', () {
      final a = _full();
      final b = _full();
      expect(a == b, isFalse);
      expect(a == a, isTrue);
      expect(a.copyWith() == a, isFalse, reason: 'copyWith returns a new instance');
      expect({a, b}, hasLength(2));
    });
  });

  group('W04 persisted fields (FirestorePromotionRepository on fake Firestore)', () {
    test('W04-D3 create persists the editor targeting fields', () async {
      final fs = FakeFirebaseFirestore();
      final created = await _repo(fs).create(
        merchantId: 'm1',
        promotion: _full().copyWith(id: '', imagePath: null),
      );
      final id = created.fold((f) => fail(f.message), (p) => p.id);
      final doc = (await fs.doc('merchants/m1/promotions/$id').get()).data()!;
      expect(doc['target_scope'], 'ville');
      expect(doc['target_zone_label'], 'Paris 11e');
      expect(doc['estimated_reach'], 250);
      expect(doc['diffusion_zone'], 'ville');
    });

    test('W04-D4 update does not reset fields it was given unchanged', () async {
      final fs = FakeFirebaseFirestore();
      await fs.doc('merchants/m1/promotions/p1').set({
        'title': 'Croissant offert',
        'subtitle': 'Sub',
        'date_from': Timestamp.fromDate(DateTime(2026, 1, 1)),
        'date_to': Timestamp.fromDate(DateTime(2026, 12, 31)),
        'client_type': 'payant',
        'is_online': false,
        'target_segments': ['vip'],
        'diffusion_zone': 'ville',
        'target_scope': 'ville',
        'target_zone_label': 'Paris 11e',
        'estimated_reach': 250,
        'view_count': 7,
      });
      final snap = await fs.doc('merchants/m1/promotions/p1').get();
      final loaded = PromotionDto.fromFirestore(snap, 'm1')!.toDomain();

      final r = await _repo(fs).update(loaded.copyWith(isOnline: true));
      expect(r.isRight, isTrue);
      final doc = (await fs.doc('merchants/m1/promotions/p1').get()).data()!;
      expect(doc['is_online'], isTrue);
      expect(doc['estimated_reach'], 250, reason: 'a toggle must not reset reach');
      expect(doc['target_scope'], 'ville');
      expect(doc['target_zone_label'], 'Paris 11e');
      expect(doc['view_count'], 7, reason: 'server-incremented counter untouched');
    });

    test('W04-C3 an in-memory clear is not a persisted clear (omitted wire key)',
        () async {
      final fs = FakeFirebaseFirestore();
      await fs.doc('merchants/m1/promotions/p1').set({
        'title': 't',
        'subtitle': 's',
        'date_from': Timestamp.fromDate(DateTime(2026)),
        'date_to': Timestamp.fromDate(DateTime(2027)),
        'client_type': 'payant',
        'is_online': true,
        'target_segments': <String>[],
        'diffusion_zone': 'ville',
        'image_url': 'https://cdn/x.jpg',
      });
      final snap = await fs.doc('merchants/m1/promotions/p1').get();
      final loaded = PromotionDto.fromFirestore(snap, 'm1')!.toDomain();

      // No editor offers "remove image / zone"; a null reaching the mapper
      // means "not set here", so the wire map omits the key and Firestore
      // keeps the stored value.
      final wire = PromotionDto(
        id: 'p1',
        merchantId: 'm1',
        title: 't',
        subtitle: 's',
        dateFrom: DateTime(2026),
        dateTo: DateTime(2027),
        clientType: 'payant',
        isOnline: true,
      ).toFirestore();
      expect(wire.containsKey('image_url'), isFalse);
      expect(wire.containsKey('diffusion_zone'), isFalse);

      await _repo(fs).update(loaded.copyWith(imageUrl: null, diffusionZone: null));
      final doc = (await fs.doc('merchants/m1/promotions/p1').get()).data()!;
      expect(doc['image_url'], 'https://cdn/x.jpg');
      expect(doc['diffusion_zone'], 'ville');
    });

    test('W04-C4 decoding: missing dates fall back to "now" (kept as-is)', () async {
      final fs = FakeFirebaseFirestore();
      await fs.doc('merchants/m1/promotions/p1').set({'title': 't'});
      final before = DateTime.now();
      final snap = await fs.doc('merchants/m1/promotions/p1').get();
      final p = PromotionDto.fromFirestore(snap, 'm1')!.toDomain();
      final after = DateTime.now();
      for (final d in [p.dateFrom, p.dateTo]) {
        expect(d.isBefore(before), isFalse);
        expect(d.isAfter(after), isFalse);
      }
      expect(p.selectedClientType, ClientType.gratuit);
      expect(p.isOnline, isFalse);
      expect(p.targetSegments, isEmpty);
    });
  });
}
