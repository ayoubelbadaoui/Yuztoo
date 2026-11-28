// W06 — both search consumers on typed MerchantSearchHit results.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/merchant_associations/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant_associations/domain/entities/association_member.dart';
import 'package:flutter_yuztoo/feature/merchant_associations/domain/entities/merchant_association.dart';
import 'package:flutter_yuztoo/feature/merchant_associations/presentation/association_detail_screen.dart';
import 'package:flutter_yuztoo/feature/merchant_partners/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant_partners/domain/entities/merchant_partner.dart';
import 'package:flutter_yuztoo/feature/merchant_partners/presentation/partner_invite_sheet.dart';

class _FakeSearch implements MerchantSearch {
  _FakeSearch(this.hits);
  final List<MerchantSearchHit> hits;
  final queries = <String>[];
  @override
  Future<List<MerchantSearchHit>> search(String query,
      {String? merchantType}) async {
    queries.add(query);
    return hits;
  }
}

const _bakery = MerchantSearchHit(
  id: 'mB',
  name: 'Boulangerie Martin',
  city: 'Belfort',
  logoUrl: 'https://cdn/b.png',
  merchantType: 'b2b',
  category: 'Boulangerie & Pâtisserie',
);
const _existing = MerchantSearchHit(
  id: 'mA', name: 'Déjà Membre', city: 'Belfort', merchantType: 'b2c',
  category: '');
const _viewer = MerchantSearchHit(
  id: 'v1', name: 'Moi', city: 'Belfort', merchantType: 'b2c', category: '');

Future<void> _frames(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('W06-C7 partner invite sheet: typed hits shown, pick returns partner',
      (tester) async {
    final search = _FakeSearch(const [_bakery]);
    MerchantPartner? picked;
    await tester.pumpWidget(ProviderScope(
      overrides: [merchantSearchProvider.overrideWithValue(search)],
      child: MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () async {
                picked = await showModalBottomSheet<MerchantPartner>(
                  context: ctx,
                  isScrollControlled: true,
                  builder: (_) => const PartnerInviteSheet(merchantId: 'm1'),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await _frames(tester);
    await tester.enterText(find.byType(TextField), 'boul');
    await tester.pump(const Duration(milliseconds: 400)); // debounce
    await _frames(tester);
    expect(search.queries, ['boul']);
    expect(find.text('Boulangerie Martin'), findsOneWidget);

    await tester.tap(find.text('Boulangerie Martin'));
    await _frames(tester);
    expect(picked, isNotNull);
    expect(picked!.merchantId, 'm1');
    expect(picked!.partnerMerchantId, 'mB');
    expect(picked!.partnerName, 'Boulangerie Martin');
    expect(picked!.partnerCity, 'Belfort');
    expect(picked!.partnerLogoUrl, 'https://cdn/b.png');
    expect(picked!.partnerMerchantType, 'b2b');
  });

  testWidgets(
      'W06-C8 association add-member sheet: typed hits, existing members and '
      'the founder excluded', (tester) async {
    const association = MerchantAssociation(
        id: 'as1', name: 'Les Commerçants', founderMerchantId: 'v1');
    AssociationMember member(String id) => AssociationMember(
          merchantId: id,
          associationId: 'as1',
          merchantName: id,
          status: AssociationMemberStatus.approved,
        );
    final search = _FakeSearch(const [_existing, _viewer, _bakery]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        merchantSearchProvider.overrideWithValue(search),
        merchantAssociationMembershipProvider('v1').overrideWith((ref) =>
            Stream.value(MerchantAssociationMembership(
                association: association, member: member('v1')))),
        associationMembersProvider('as1')
            .overrideWith((ref) => Stream.value([member('v1'), member('mA')])),
      ],
      child: const MaterialApp(
        home: AssociationDetailScreen(
            associationId: 'as1', viewerMerchantId: 'v1'),
      ),
    ));
    await _frames(tester);
    final add = find.text('Ajouter un commerce');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await _frames(tester);
    await tester.enterText(find.byType(TextField).last, 'boul');
    await tester.pump(const Duration(milliseconds: 400)); // debounce
    await _frames(tester);
    expect(search.queries, ['boul']);
    expect(find.text('Boulangerie Martin'), findsOneWidget);
    expect(find.text('Déjà Membre'), findsNothing);
    expect(find.text('Moi'), findsNothing);
  });
}
