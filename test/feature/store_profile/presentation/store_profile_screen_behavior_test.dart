// W08 — behaviour of the real StoreProfileScreen, pinned before the
// decomposition and re-run after every step.
//
// Named production cases from the brief, plus the per-merchant state that a
// reused screen State carries over when the shell switches merchant (the
// shell keys this screen by ScreenId, not by merchant).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/client_home/application/providers.dart';
import 'package:flutter_yuztoo/feature/loyalty/application/client_loyalty_providers.dart'
    show pendingDirectVisitCelebrationProvider;
import 'package:flutter_yuztoo/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/entities/client_merchant_loyalty_progress.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/repositories/merchant_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/merchant_repository_provider.dart';
import 'package:flutter_yuztoo/feature/store_profile/application/providers.dart';
import 'package:flutter_yuztoo/feature/storefront/application/profile_view_providers.dart'
    show recordProfileViewProvider;
import 'package:flutter_yuztoo/feature/storefront/presentation/widgets/storefront_colors.dart';

import 'store_profile_harness.dart';

int activeHearts(WidgetTester t) => t
    .widgetList<Icon>(find.byIcon(Icons.favorite_rounded))
    .where((i) => i.size == 22 && i.color == StorefrontColors.primaryGold)
    .length;

void setScanIntent(WidgetTester t) =>
    containerOf(t).read(pendingVitrineScanIntentProvider.notifier).state =
        VitrineScanIntent.fromQrOrNfc;

void openMerchant(WidgetTester t, String id, {String? promotionId}) {
  final c = containerOf(t);
  c.read(selectedStoreMerchantIdProvider.notifier).state = id;
  c.read(pendingStorePromotionIdProvider.notifier).state = promotionId;
}

/// Counts merchant reads made while the storefront is open.
class _CountingMerchantRepo implements MerchantRepository {
  int reads = 0;
  @override
  Future<Result<List<Merchant>>> getMerchantsByIds(List<String> ids) async {
    reads++;
    return const Right(<Merchant>[]);
  }

  @override
  Future<Result<Merchant?>> getMerchantById(String merchantId) async {
    reads++;
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  group('W08 brief cases (production screen)', () {
    testWidgets(
        'W08-P1 scan while follow state loads, rebuilt twice → funnel runs '
        'once, after the follow list is ready', (t) async {
      final followed = StreamController<List<String>>();
      addTearDown(followed.close);
      final scan = FakeScanVisit();
      final h = StoreProfileHarness(scan: scan, extraOverrides: [
        followedMerchantIdsForCurrentUserProvider
            .overrideWith((ref) => followed.stream),
      ]);
      await t.pumpWidget(h.app());
      setScanIntent(t);
      await frames(t);
      await t.tap(find.text('Horaires'));
      await frames(t, 4);
      await t.tap(find.text('Accueil'));
      await frames(t, 4);
      expect(scan.calls, isEmpty, reason: 'must wait for the follow list');

      followed.add(const []);
      await frames(t);
      expect(scan.calls, hasLength(1));
      expect(scan.calls.single.ready, isTrue);
      expect(scan.calls.single.isFollowing, isFalse);

      await t.tap(find.text('Horaires'));
      await frames(t, 4);
      await t.tap(find.text('Accueil'));
      await frames(t, 4);
      expect(scan.calls, hasLength(1), reason: 'one-shot per visit');
    });

    testWidgets('W08-P2 reversed heart completions: the latest tap wins',
        (t) async {
      final hearts = FakeHeartSaves();
      final h = StoreProfileHarness(hearts: hearts);
      await h.follow('m1');
      await t.pumpWidget(h.app());
      await frames(t);
      expect(activeHearts(t), 1);

      final heartIcons = find.byWidgetPredicate(
          (w) => w is Icon && w.icon == Icons.favorite_rounded && w.size == 22);
      await t.tap(heartIcons.at(1)); // level 2
      await t.pump();
      await t.tap(heartIcons.at(2)); // level 3
      await t.pump();
      expect(hearts.calls, [2, 3]);
      expect(activeHearts(t), 3);

      hearts.complete(1); // newer save finishes first
      await frames(t, 4);
      hearts.complete(0, ok: false); // older save fails late: ignored
      await frames(t, 4);
      expect(activeHearts(t), 3);
      expect(find.text('Échec de la sauvegarde du favori'), findsNothing);
    });

    testWidgets(
        'W08-P3 promotion deep link for another merchant: no sheet here; '
        'then opening that merchant shows it', (t) async {
      final h = StoreProfileHarness(shops: {
        'm1': (shop(), [promo()]),
        'm2': (
          shop(id: 'm2', name: 'Pâtisserie Élise'),
          [promo(id: 'p2', merchantId: 'm2', title: 'Tarte offerte')],
        ),
      });
      await t.pumpWidget(h.app());
      await frames(t);
      containerOf(t).read(pendingStorePromotionIdProvider.notifier).state = 'p2';
      await t.tap(find.text('Horaires')); // any rebuild
      await frames(t);
      expect(find.text('Fermer'), findsNothing, reason: 'p2 is not m1\'s');

      openMerchant(t, 'm2', promotionId: 'p2');
      await frames(t);
      expect(find.text('Fermer'), findsOneWidget,
          reason: 'the detail sheet of m2\'s promotion opens');
    });

    testWidgets('W08-P4 dispose while the follow coachmark is visible',
        (t) async {
      final h = StoreProfileHarness(
          scan: FakeScanVisit(const ScanVisitNotFollowing()));
      await t.pumpWidget(h.app());
      setScanIntent(t);
      await frames(t, 20);
      expect(find.text('Plus tard'), findsOneWidget);

      h.showScreen.value = false;
      await frames(t);
      expect(find.text('Plus tard'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('W08-C1 guest scan → connect sheet, can continue without account',
        (t) async {
      final h = StoreProfileHarness(
        initialAuth: const Unauthenticated(),
        scan: FakeScanVisit(const ScanVisitGuest()),
      );
      await t.pumpWidget(h.app());
      setScanIntent(t);
      await frames(t, 20);
      expect(find.text('Continuer sans compte'), findsOneWidget);
      await t.tap(find.text('Continuer sans compte'));
      await frames(t);
      expect(find.text('Continuer sans compte'), findsNothing);
      expect(find.text('Boulangerie du Coin'), findsWidgets);
    });

    testWidgets(
        'W08-C3 scan after following → funnel sees the follow and a recorded '
        'visit triggers the celebration (live passage path)', (t) async {
      final scan = FakeScanVisit(
          const ScanVisitVisitRecorded(ClientMerchantLoyaltyProgress.empty()));
      final h = StoreProfileHarness(scan: scan);
      await h.follow('m1');
      await t.pumpWidget(h.app());
      setScanIntent(t);
      await frames(t, 20);
      expect(scan.calls.single.isFollowing, isTrue);
      expect(scan.calls.single.ready, isTrue);
      expect(containerOf(t).read(pendingDirectVisitCelebrationProvider), 'm1');
      expect(containerOf(t).read(pendingVitrineScanIntentProvider),
          VitrineScanIntent.none,
          reason: 'the one-shot intent is consumed');
    });

    testWidgets(
        'W08-C4 viewer switched while the page loads → the view is recorded '
        'for the current viewer only', (t) async {
      final views = <String>[];
      final h = StoreProfileHarness(extraOverrides: [
        recordProfileViewProvider.overrideWithValue(
            ({required String merchantId, required String viewerId}) async =>
                views.add('$viewerId::$merchantId')),
      ]);
      await t.pumpWidget(h.app());
      containerOf(t).read(h.testAuthProvider.notifier).state =
          signedIn('client-2'); // before the page data resolves
      await frames(t);
      expect(views, ['client-2::m1']);
    });

    testWidgets('W08-C2 follow → local follower count +1 before the server',
        (t) async {
      final h = StoreProfileHarness();
      await t.pumpWidget(h.app());
      await frames(t);
      expect(find.text('0 abonné'), findsOneWidget);
      await t.tap(find.text('Suivre ce commerce').first);
      await frames(t, 20);
      expect(find.text('1 abonné'), findsOneWidget);
    });
  });

  group('W08 follower count read', () {
    testWidgets(
        'W08-D4 an idle storefront reads the follower count once, not on '
        'every rebuild', (t) async {
      final repo = _CountingMerchantRepo();
      final h = StoreProfileHarness(extraOverrides: [
        merchantRepositoryProvider.overrideWithValue(repo),
      ]);
      await t.pumpWidget(h.app());
      await frames(t, 60); // 3 s of an idle, open storefront
      expect(repo.reads, lessThanOrEqualTo(2),
          reason: 'each rebuild must not create a new count provider + read');
    });
  });

  group('W08 per-merchant state in a reused screen (shell keeps the State)', () {
    testWidgets(
        'W08-D1 a second promotion deep link (another merchant) opens its sheet',
        (t) async {
      final h = StoreProfileHarness(shops: {
        'm1': (shop(), [promo()]),
        'm2': (
          shop(id: 'm2', name: 'Pâtisserie Élise'),
          [promo(id: 'p2', merchantId: 'm2', title: 'Tarte offerte')],
        ),
      });
      await t.pumpWidget(h.app());
      await frames(t);
      openMerchant(t, 'm1', promotionId: 'p1');
      await t.tap(find.text('Horaires'));
      await frames(t);
      expect(find.text('Fermer'), findsOneWidget);
      await t.tap(find.text('Fermer'));
      await frames(t);

      openMerchant(t, 'm2', promotionId: 'p2');
      await frames(t);
      expect(find.text('Fermer'), findsOneWidget,
          reason: 'notification for m2 tapped while m1 is open');
    });

    testWidgets('W08-D2 scanning another merchant runs its scan funnel',
        (t) async {
      final scan = FakeScanVisit();
      final h = StoreProfileHarness(
        shops: {
          'm1': (shop(), const []),
          'm2': (shop(id: 'm2', name: 'Pâtisserie Élise'), const []),
        },
        scan: scan,
      );
      await t.pumpWidget(h.app());
      setScanIntent(t);
      await frames(t);
      expect(scan.calls.map((c) => c.merchantId), ['m1']);

      openMerchant(t, 'm2');
      setScanIntent(t);
      await frames(t);
      expect(scan.calls.map((c) => c.merchantId), ['m1', 'm2']);
    });

    testWidgets('W08-D3 follower +1 of one merchant does not leak to the next',
        (t) async {
      final h = StoreProfileHarness(shops: {
        'm1': (shop(), const []),
        'm2': (shop(id: 'm2', name: 'Pâtisserie Élise'), const []),
      });
      await t.pumpWidget(h.app());
      await frames(t);
      await t.tap(find.text('Suivre ce commerce').first);
      await frames(t, 20);
      expect(find.text('1 abonné'), findsOneWidget);

      openMerchant(t, 'm2');
      await frames(t);
      expect(find.text('Pâtisserie Élise'), findsWidgets);
      expect(find.text('0 abonné'), findsOneWidget);
    });
  });
}
