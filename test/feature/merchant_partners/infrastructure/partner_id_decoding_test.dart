// W06 — `partner_merchant_id` decoding at the real adapter boundary
// (FirestoreMerchantPartnerRepository on fake Firestore). Legacy partner rows
// store a DocumentReference; newer ones a string id.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/merchant_partners/infrastructure/dto/merchant_partner_dto.dart';
import 'package:flutter_yuztoo/feature/merchant_partners/infrastructure/merchant_partner_repository_impl.dart';

Future<String> _decodedId(FakeFirebaseFirestore db, Object? raw) async {
  await db.doc('merchants/m1/partners/row').set({
    'partner_merchant_id': raw,
    'partner_name': 'Imigo',
  });
  final partners =
      await FirestoreMerchantPartnerRepository(db).getMerchantPartners('m1').first;
  return partners.single.partnerMerchantId;
}

void main() {
  group('W06 partner_merchant_id decoding (adapter)', () {
    test('W06-D1 DocumentReference id is decoded to the referenced doc id',
        () async {
      final db = FakeFirebaseFirestore();
      expect(await _decodedId(db, db.doc('merchants/p-ref')), 'p-ref');
    });

    test('W06-D1b string id is trimmed', () async {
      final db = FakeFirebaseFirestore();
      expect(await _decodedId(db, '  p-str  '), 'p-str');
    });

    test('W06-C1 plain string id decoded as-is', () async {
      final db = FakeFirebaseFirestore();
      expect(await _decodedId(db, 'p-str'), 'p-str');
    });

    test('W06-C2 missing / non-id values decode to empty (row kept, id unknown)',
        () async {
      final db = FakeFirebaseFirestore();
      expect(await _decodedId(db, null), '');
      final db2 = FakeFirebaseFirestore();
      expect(await _decodedId(db2, 42), '');
    });
  });

  // Moved from discovery_recommended_partners_test (the decoder left the
  // domain): same cases, adapter contract ('' = unknown, discovery skips it).
  group('MerchantPartnerDto.partnerMerchantIdFromWire', () {
    test('reads string partner_merchant_id', () {
      expect(MerchantPartnerDto.partnerMerchantIdFromWire('imigo-id'), 'imigo-id');
    });
    test('trims string ids', () {
      expect(MerchantPartnerDto.partnerMerchantIdFromWire('  imigo-id  '),
          'imigo-id');
    });
    test('missing or empty → empty (skipped by discovery)', () {
      expect(MerchantPartnerDto.partnerMerchantIdFromWire(null), '');
      expect(MerchantPartnerDto.partnerMerchantIdFromWire(''), '');
      expect(MerchantPartnerDto.partnerMerchantIdFromWire('   '), '');
    });
    test('DocumentReference → referenced id', () {
      final db = FakeFirebaseFirestore();
      expect(MerchantPartnerDto.partnerMerchantIdFromWire(db.doc('merchants/x')),
          'x');
    });
  });
}
