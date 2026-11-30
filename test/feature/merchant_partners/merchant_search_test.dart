// W06 — typed partner/association search (FirestoreMerchantSearch on fake
// Firestore) must reproduce the pre-refactor ranking exactly.
//
// fixtures/merchant_search_golden.json was produced by the old inline
// algorithm (searchMerchantsProvider @ 81da6e2b, copied verbatim into a
// temporary probe) on the fixtures below.
import 'dart:convert';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/merchant_partners/domain/merchant_search.dart';
import 'package:flutter_yuztoo/feature/merchant_partners/infrastructure/firestore_merchant_search.dart';

const fixtures = <(String, Map<String, dynamic>)>[
  ('a01', {'name': 'Boulangerie Martin', 'category_id': 'bouche_boulangerie', 'city': 'Belfort', 'merchant_type': 'b2c'}),
  ('a02', {'name': 'Le Fournil', 'subcategory_title': 'Boulangerie & Pâtisserie', 'categories': ['Pain'], 'city': 'Héricourt'}),
  ('a03', {'name': 'Café du Centre', 'category_id': 'bouche_cafe', 'city': 'Belfort', 'logo_url': 'https://cdn/c.png'}),
  ('a04', {'name': 'CADENCE', 'categories': ['Mode'], 'merchant_type': 'b2b', 'city': 'Montbéliard'}),
  ('a05', {'display_name': 'Pâtisserie Élise', 'name': 'Elise SARL', 'merchant_type': 'weird'}),
  ('a06', {'name': 'Boucherie Dupont', 'category_id': 'bouche_boucherie', 'merchant_type': 'b2b'}),
  ('a07', {'name': 'Zen', 'category_id': 'commerce', 'categories': <String>[]}),
  ('a08', {'name': 'alpha boulange', 'categories': ['  Boulangerie  ', '', 3]}),
  ('a09', {'name': 'Alpha Boulange B', 'categories': ['Boulangerie']}),
  ('a10', {'category_id': 'bouche_cafe'}),
  ('a11', {'name': 'Fromages Lucie', 'subcategory_title': 'Fromagerie & Crèmerie', 'category_id': 'bouche_fromagerie'}),
];

const queries = <(String, String?)>[
  ('boulangerie', null),
  ('patisserie', null),
  ('PÂTISSERIE', null),
  ('cafe', null),
  ('ca', null),
  ('bouche', null),
  ('fromage', null),
  ('zzz', null),
  ('   ', null),
  ('boulangerie', 'b2b'),
  ('bouche', 'b2b'),
  ('bouche', 'b2c'),
];

Future<FakeFirebaseFirestore> _seeded() async {
  final db = FakeFirebaseFirestore();
  for (final (id, data) in fixtures) {
    await db.collection('merchants').doc(id).set({...data, 'status': 'active'});
  }
  return db;
}

String _row(MerchantSearchHit h) =>
    '${h.id}|${h.name}|${h.city}|${h.logoUrl}|${h.merchantType}|${h.category}';

void main() {
  final golden = (jsonDecode(File(
              'test/feature/merchant_partners/fixtures/merchant_search_golden.json')
          .readAsStringSync()) as Map<String, dynamic>)
      .map((k, v) => MapEntry(k, (v as List).cast<String>()));

  group('W06 typed merchant search — golden master', () {
    test('W06-C3a golden covers every fixture query', () {
      expect(golden.keys.toSet(),
          {for (final (q, t) in queries) '$q|${t ?? ''}'});
    });

    for (final (q, type) in queries) {
      test('W06-C3 [$q|${type ?? ''}] reproduces the old ranking and rows',
          () async {
        final hits = await FirestoreMerchantSearch(await _seeded())
            .search(q, merchantType: type);
        expect(hits.map(_row).toList(), golden['$q|${type ?? ''}']);
      });
    }
  });

  group('W06 typed merchant search — limits and decoding', () {
    test('W06-C4 only 200 merchants are candidates (the 201st is not read)',
        () async {
      // Real Firestore returns the first 200 by document id;
      // fake_cloud_firestore applies limit in insertion order, so the test
      // controls which document is the 201st by inserting it last.
      Future<List<String>> run({required bool matchFirst}) async {
        final db = FakeFirebaseFirestore();
        if (matchFirst) {
          await db.collection('merchants').doc('m').set({'status': 'active', 'name': 'Boulangerie'});
        }
        for (var i = 0; i < 200; i++) {
          await db.collection('merchants').doc('a$i').set({'status': 'active', 'name': 'Zen $i'});
        }
        if (!matchFirst) {
          await db.collection('merchants').doc('m').set({'status': 'active', 'name': 'Boulangerie'});
        }
        final hits = await FirestoreMerchantSearch(db).search('boulangerie');
        return hits.map((h) => h.id).toList();
      }

      expect(await run(matchFirst: true), ['m']);
      expect(await run(matchFirst: false), isEmpty);
    });

    test('W06-C5 type filter runs before the 20-result limit', () async {
      final db = FakeFirebaseFirestore();
      for (var i = 0; i < 25; i++) {
        await db.collection('merchants').doc('c$i')
            .set({'status': 'active', 'name': 'Boulangerie $i', 'merchant_type': 'b2c'});
      }
      for (var i = 0; i < 3; i++) {
        await db.collection('merchants').doc('p$i')
            .set({'status': 'active', 'name': 'Boulangerie pro $i', 'merchant_type': 'b2b'});
      }
      final all = await FirestoreMerchantSearch(db).search('boulangerie');
      expect(all, hasLength(20));
      final pros = await FirestoreMerchantSearch(db)
          .search('boulangerie', merchantType: 'b2b');
      expect(pros.map((h) => h.id).toSet(), {'p0', 'p1', 'p2'});
    });

    test('W06-C6 wrongly typed fields read as missing (search still works)',
        () async {
      final db = FakeFirebaseFirestore();
      await db.collection('merchants').doc('x').set({
        'status': 'active',
        'name': 42,
        'categories': 'not-a-list',
        'category_id': 'bouche_boulangerie',
        'city': ['Belfort'],
      });
      final hits = await FirestoreMerchantSearch(db).search('boulangerie');
      expect(hits.map(_row), ['x|||null|b2c|bouche_boulangerie']);
    });

    test('PART-1 only active (visible) stores are partner candidates', () async {
      // Prod 2026-11-30: 22 of 69 stores are « inactive » (never shown to
      // clients) and were offered as partners.
      final db = FakeFirebaseFirestore();
      await db.collection('merchants').doc('on')
          .set({'status': 'active', 'name': 'Boulangerie en ligne'});
      await db.collection('merchants').doc('off')
          .set({'status': 'inactive', 'name': 'Boulangerie hors ligne'});
      final hits = await FirestoreMerchantSearch(db).search('boulangerie');
      expect(hits.map((h) => h.id), ['on']);
    });

    test('W06-C6b empty / punctuation-only query returns nothing', () async {
      final db = await _seeded();
      expect(await FirestoreMerchantSearch(db).search('  '), isEmpty);
      expect(rankMerchantSearchCandidates(const [], 'x'), isEmpty);
    });
  });
}
