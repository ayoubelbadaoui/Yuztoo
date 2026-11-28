// W05 — ActiveValidationRequest wire format, exercised through the real
// FirestoreActiveValidationRepository on a fake Firestore. Runs unchanged
// before and after the codec moved from the domain entity to infrastructure.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/entities/active_validation_request.dart';
import 'package:flutter_yuztoo/feature/loyalty/infrastructure/active_validation_firestore_mapper.dart';
import 'package:flutter_yuztoo/feature/loyalty/infrastructure/firestore_active_validation_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/loyalty_program_config.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/loyalty_program_firestore_mapper.dart';

const _program = LoyaltyProgramConfig(programEnabled: true, visitsRequired: 8);
const _path = 'merchants/m1/active_validations/c1';

Future<Map<String, dynamic>> _stored(FakeFirebaseFirestore fs) async =>
    (await fs.doc(_path).get()).data()!;

void main() {
  late FakeFirebaseFirestore fs;
  late FirestoreActiveValidationRepository repo;
  setUp(() {
    fs = FakeFirebaseFirestore();
    repo = FirestoreActiveValidationRepository(firestore: fs);
  });

  group('W05 active validation — write payloads', () {
    test('W05-C1 vitrine create: exact keys, server timestamp, no photo when null',
        () async {
      final r = await repo.createForClient(
        merchantId: 'm1',
        clientUid: 'c1',
        clientDisplayName: 'Sara',
        programSnapshot: _program,
      );
      expect(r.isRight, isTrue);
      final doc = await _stored(fs);
      expect(doc.keys.toSet(), {
        'client_uid',
        'client_display_name',
        'status',
        'created_at',
        'program_snapshot',
      });
      expect(doc['client_uid'], 'c1');
      expect(doc['client_display_name'], 'Sara');
      expect(doc['status'], 'awaiting');
      expect(doc['created_at'], isA<Timestamp>(),
          reason: 'FieldValue.serverTimestamp() resolved by Firestore');
      expect(doc['program_snapshot'],
          LoyaltyProgramFirestoreMapper.toFirestoreMap(_program));
    });

    test('W05-C2 vitrine create: blank photo omitted, real photo trimmed',
        () async {
      await repo.createForClient(
          merchantId: 'm1', clientUid: 'c1', clientDisplayName: 'Sara',
          clientPhotoUrl: '   ', programSnapshot: _program);
      expect((await _stored(fs)).containsKey('client_photo_url'), isFalse);

      await fs.doc(_path).delete();
      await repo.createForClient(
          merchantId: 'm1', clientUid: 'c1', clientDisplayName: 'Sara',
          clientPhotoUrl: '  https://cdn/p.jpg ', programSnapshot: _program);
      expect((await _stored(fs))['client_photo_url'], 'https://cdn/p.jpg');
    });

    test('W05-C3 BLE create: vitrine fields + source, BLE timestamp, trimmed name',
        () async {
      await repo.createBleSession(
        merchantId: 'm1',
        clientUid: 'c1',
        clientDisplayName: 'Sara',
        programSnapshot: _program,
        merchantDisplayName: '  Boulangerie  ',
      );
      final doc = await _stored(fs);
      expect(doc.keys.toSet(), {
        'client_uid',
        'client_display_name',
        'status',
        'created_at',
        'program_snapshot',
        'source',
        'client_ble_connected_at',
        'merchant_display_name',
      });
      expect(doc['source'], 'ble');
      expect(doc['client_ble_connected_at'], isA<Timestamp>());
      expect(doc['merchant_display_name'], 'Boulangerie');
    });

    test('W05-C4 BLE create: blank merchant name omitted', () async {
      await repo.createBleSession(
        merchantId: 'm1', clientUid: 'c1', clientDisplayName: 'Sara',
        programSnapshot: _program, merchantDisplayName: '   ');
      expect((await _stored(fs)).containsKey('merchant_display_name'), isFalse);
    });

    test('W05-C5 recycled doc id = clientUid; stale awaiting session replaced',
        () async {
      await fs.doc(_path).set({
        'status': 'awaiting',
        'cancel_reason': 'old',
        'declared_spend_euros': 12.5,
      });
      await repo.createForClient(
          merchantId: 'm1', clientUid: 'c1', clientDisplayName: 'Sara',
          programSnapshot: _program);
      // Same document (id = clientUid) is recycled, not a new random id.
      // (Checked by path: fake_cloud_firestore drops a deleted-then-set doc
      // from collection queries, which real Firestore does not.)
      final doc = await _stored(fs);
      expect(doc['client_uid'], 'c1');
      expect(doc['client_display_name'], 'Sara');
      expect(doc.containsKey('cancel_reason'), isFalse);
      expect(doc.containsKey('declared_spend_euros'), isFalse);
    });

    test('W05-C6 merchant BLE confirm merges a timestamp, keeps the session',
        () async {
      await repo.createBleSession(
        merchantId: 'm1', clientUid: 'c1', clientDisplayName: 'Sara',
        programSnapshot: _program, merchantDisplayName: 'B');
      await repo.markMerchantBleConnected(merchantId: 'm1', clientUid: 'c1');
      final doc = await _stored(fs);
      expect(doc['merchant_ble_connected_at'], isA<Timestamp>());
      expect(doc['client_display_name'], 'Sara');
    });
  });

  group('W05 active validation — mapper (infrastructure)', () {
    test('W05-C11 create payloads use the server-timestamp sentinel', () {
      final vitrine = ActiveValidationFirestoreMapper.createPayload(
          clientUid: 'c1', clientDisplayName: 'Sara', programSnapshot: _program);
      final ble = ActiveValidationFirestoreMapper.bleCreatePayload(
          clientUid: 'c1', clientDisplayName: 'Sara', programSnapshot: _program,
          merchantDisplayName: 'B');
      expect(vitrine['created_at'], isA<FieldValue>());
      expect(ble['created_at'], isA<FieldValue>());
      expect(ble['client_ble_connected_at'], isA<FieldValue>());
      expect(ActiveValidationFirestoreMapper.statusToWire(
          ActiveValidationStatus.cancelled), 'cancelled');
    });
  });

  group('W05 active validation — read compatibility', () {
    test('W05-C7 full document maps every field', () async {
      final t = DateTime(2026, 5, 1, 10);
      await fs.doc(_path).set({
        'client_uid': 'c1',
        'client_display_name': 'Sara',
        'client_photo_url': 'https://cdn/p.jpg',
        'status': 'completed',
        'program_snapshot': LoyaltyProgramFirestoreMapper.toFirestoreMap(_program),
        'created_at': Timestamp.fromDate(t),
        'opened_at': Timestamp.fromDate(t.add(const Duration(minutes: 1))),
        'cancel_reason': 'x',
        'declared_spend_euros': 12,
        'result_validated_delta': 1.0,
        'result_spend_delta': 12,
        'completed_at': Timestamp.fromDate(t.add(const Duration(minutes: 2))),
        'source': 'ble',
        'client_ble_connected_at': Timestamp.fromDate(t),
        'merchant_ble_connected_at': Timestamp.fromDate(t),
        'merchant_display_name': '  Boulangerie ',
      });
      final r = await repo.getClientSession(merchantId: 'm1', clientUid: 'c1');
      final s = r.fold((f) => fail(f.message), (s) => s)!;
      expect(s.merchantId, 'm1');
      expect(s.clientUid, 'c1');
      expect(s.clientDisplayName, 'Sara');
      expect(s.clientPhotoUrl, 'https://cdn/p.jpg');
      expect(s.status, ActiveValidationStatus.completed);
      expect(s.programSnapshot, _program);
      expect(s.createdAt, t);
      expect(s.openedAt, t.add(const Duration(minutes: 1)));
      expect(s.cancelReason, 'x');
      expect(s.declaredSpendEuros, 12.0);
      expect(s.resultValidatedDelta, 1);
      expect(s.resultSpendDelta, 12.0);
      expect(s.completedAt, t.add(const Duration(minutes: 2)));
      expect(s.source, ActiveValidationSource.ble);
      expect(s.isMerchantBleConnected, isTrue);
      expect(s.merchantDisplayName, 'Boulangerie');
    });

    test('W05-C8 legacy / missing / unknown values use the old defaults', () async {
      await fs.doc(_path).set({'status': 'weird', 'source': 'nfc'});
      final r = await repo.getClientSession(merchantId: 'm1', clientUid: 'c1');
      final s = r.fold((f) => fail(f.message), (s) => s)!;
      expect(s.clientDisplayName, '');
      expect(s.clientPhotoUrl, isNull);
      expect(s.status, ActiveValidationStatus.awaiting);
      expect(s.source, ActiveValidationSource.vitrine);
      expect(s.programSnapshot, LoyaltyProgramConfig.initial());
      expect([s.createdAt, s.openedAt, s.completedAt, s.declaredSpendEuros,
              s.merchantDisplayName], everyElement(isNull));
    });

    test('W05-C9 no document → null session (not a failure)', () async {
      final r = await repo.getClientSession(merchantId: 'm1', clientUid: 'c1');
      expect(r.fold((_) => 'failure', (s) => s), isNull);
    });

    test('W05-C10 merchant queue: awaiting only, expired sessions dropped',
        () async {
      final now = DateTime.now();
      await fs.doc('merchants/m1/active_validations/fresh').set({
        'status': 'awaiting',
        'created_at': Timestamp.fromDate(now.subtract(const Duration(minutes: 2))),
      });
      await fs.doc('merchants/m1/active_validations/stale').set({
        'status': 'awaiting',
        'created_at': Timestamp.fromDate(now.subtract(const Duration(minutes: 20))),
      });
      await fs.doc('merchants/m1/active_validations/done').set({
        'status': 'completed',
        'created_at': Timestamp.fromDate(now),
      });
      final queue = await repo.watchMerchantQueue('m1').first;
      expect(queue.map((s) => s.clientUid), ['fresh']);
    });
  });
}
