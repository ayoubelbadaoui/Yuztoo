// W02 — production promotion screen: publish + notify outcomes.
//
// Drives the real PromotionsManagementScreen and the real
// setPromotionOnlineProvider / NotifyFollowersOfPromotion wiring; only the
// external dependencies (Firestore repositories, ownership check, merchant
// lookup) are faked.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart'
    as auth_providers;
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/providers.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/use_cases/notify_followers_of_promotion.dart';
import 'package:flutter_yuztoo/feature/client_notification/domain/repositories/client_notification_repository.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/domain/repositories/followed_merchants_repository.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/repositories/client_loyalty_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant_partners/application/providers.dart'
    as partners_providers;
import 'package:flutter_yuztoo/feature/promotions/application/providers.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/entities/promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/promotion_failure.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/repositories/promotion_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/infrastructure/promotion_repository_provider.dart';
import 'package:flutter_yuztoo/feature/promotions/presentation/promotions_management_screen.dart';

const _m1 = Merchant(
  id: 'm1',
  ownerUid: 'owner-1',
  name: 'Boulangerie',
  email: '',
  phone: '',
  city: '',
);

class _Followed implements FollowedMerchantsRepository {
  _Followed(this.ids, {this.fail = false, this.delay = Duration.zero});
  final List<String> ids;
  bool fail;
  final Duration delay;
  @override
  Future<Result<List<String>>> getFollowerIds(String merchantId) async {
    await Future<void>.delayed(delay);
    return fail
        ? const Left(UnexpectedFailure(message: 'Impossible de charger les abonnés'))
        : Right(ids);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Notif implements ClientNotificationRepository {
  _Notif({this.rejectFor = const {}});
  final Set<String> rejectFor;
  int created = 0;
  @override
  Future<Result<ClientNotification>> create(ClientNotification n) async {
    if (rejectFor.contains(n.clientId)) {
      return const Left(UnexpectedFailure(message: 'permission-denied'));
    }
    created++;
    return Right(n);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Loyalty implements ClientLoyaltyRepository {
  @override
  Future<Result<Map<String, String>>> getClientSegments(String merchantId) async =>
      const Right({});
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _PromoRepo implements PromotionRepository {
  _PromoRepo({this.reject = false});
  final bool reject;
  int updates = 0;

  /// When set, the update waits for it — like a Firestore write while offline.
  Completer<void>? gate;
  @override
  Future<Result<Promotion>> update(Promotion p, {String? imageFilePath}) async {
    updates++;
    if (gate != null) await gate!.future;
    return reject
        ? const Left(PromotionUnexpectedFailure(
            message: 'Modification refusée (permission-denied)'))
        : Right(p);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Promotion _offlinePromo() => Promotion(
      id: 'p1',
      merchantId: 'm1',
      title: 'Croissant offert',
      subtitle: 'Sub',
      dateFrom: DateTime.now().subtract(const Duration(days: 1)),
      dateTo: DateTime.now().add(const Duration(days: 10)),
      selectedClientType: ClientType.gratuit,
      isOnline: false,
    );

class _Harness {
  _Harness({
    List<String> followers = const ['a', 'b'],
    bool lookupFails = false,
    Duration lookupDelay = Duration.zero,
    Set<String> rejectFor = const {},
    bool rejectUpdate = false,
  })  : followed = _Followed(followers, fail: lookupFails, delay: lookupDelay),
        notif = _Notif(rejectFor: rejectFor),
        repo = _PromoRepo(reject: rejectUpdate);

  final _Followed followed;
  final _Notif notif;
  final _PromoRepo repo;
  final ValueNotifier<bool> showScreen = ValueNotifier(true);

  Widget app() => ProviderScope(
        overrides: [
          auth_providers.authStateProvider.overrideWith(
            (ref) => const Authenticated(
              AuthUser(id: 'owner-1', email: 'm@test.com', role: 'merchant'),
            ),
          ),
          merchantPromotionsProvider
              .overrideWith((ref) async => [_offlinePromo()]),
          promotionRepositoryProvider.overrideWithValue(repo),
          currentMerchantForOwnerProvider.overrideWith((ref) async => _m1),
          merchantByIdLookupProvider.overrideWithValue(
            (id) async => Right(id == _m1.id ? _m1 : null),
          ),
          notifyFollowersOfPromotionProvider.overrideWithValue(
            NotifyFollowersOfPromotion(
              followedRepo: followed,
              notificationRepo: notif,
              loyaltyRepo: _Loyalty(),
              isOwner: (_, __) async => true,
            ),
          ),
          partners_providers.merchantPartnersProvider
              .overrideWith((ref, id) => Stream.value(const [])),
          promotionEngagementMapProvider
              .overrideWith((ref, key) async => const {}),
        ],
        child: MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: showScreen,
            builder: (_, visible, __) => visible
                ? const PromotionsManagementScreen()
                : const Scaffold(body: Text('ailleurs')),
          ),
        ),
      );
}

/// The screen has a continuous animation, so pumpAndSettle never settles.
Future<void> _frames(WidgetTester t, {int count = 10}) async {
  for (var i = 0; i < count; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// The card's on/off control: its label is the last « Hors ligne » text
/// (the first one is the status badge).
Finder get _toggle => find.text('Hors ligne').last;

Future<void> _openOfflineCard(WidgetTester t, _Harness h) async {
  await t.pumpWidget(h.app());
  await _frames(t);
  final header = find.text('Expirées / Hors ligne');
  await t.ensureVisible(header);
  await t.tap(header);
  await _frames(t);
  await t.ensureVisible(_toggle);
  await _frames(t);
}

const _recorded2 =
    'Promotion en ligne — notification enregistrée pour 2 abonnés.';
const _lookupFailed = 'Promotion en ligne, mais vos abonnés n\'ont pas été '
    'notifiés : liste des abonnés indisponible.';

void main() {
  group('W02 promotion publish → notify (production screen)', () {
    testWidgets('happy path: one publish, one record per follower, outcome shown',
        (tester) async {
      final h = _Harness();
      await _openOfflineCard(tester, h);
      await tester.tap(_toggle);
      await _frames(tester);
      expect(h.repo.updates, 1);
      expect(h.notif.created, 2);
      expect(find.text(_recorded2), findsOneWidget);
    });

    testWidgets(
        'W02-D2 delayed delivery failure is shown, publish happens once, '
        'Réessayer notifies without republishing', (tester) async {
      final h = _Harness(
          lookupFails: true, lookupDelay: const Duration(milliseconds: 120));
      await _openOfflineCard(tester, h);
      await tester.tap(_toggle);
      await _frames(tester);
      expect(h.repo.updates, 1);
      expect(h.notif.created, 0);
      expect(find.text(_lookupFailed), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);

      h.followed.fail = false;
      await tester.tap(find.text('Réessayer'));
      await _frames(tester);
      expect(h.repo.updates, 1, reason: 'retry must not republish');
      expect(h.notif.created, 2);
      expect(find.text(_recorded2), findsOneWidget);
    });

    testWidgets('W02-D4 double tap publishes and notifies exactly once',
        (tester) async {
      final h = _Harness();
      h.repo.gate = Completer<void>();
      await _openOfflineCard(tester, h);
      await tester.tap(_toggle);
      await tester.pump();
      await tester.tap(_toggle);
      await tester.pump();
      h.repo.gate!.complete();
      await _frames(tester);
      expect(h.repo.updates, 1);
      expect(h.notif.created, 2);
    });

    testWidgets('W02-D5 leaving the screen mid-publish still notifies followers',
        (tester) async {
      final h = _Harness();
      h.repo.gate = Completer<void>();
      await _openOfflineCard(tester, h);
      await tester.tap(_toggle);
      await tester.pump();
      h.showScreen.value = false; // merchant navigates away
      await tester.pump();
      expect(find.text('ailleurs'), findsOneWidget);
      h.repo.gate!.complete();
      await _frames(tester);
      expect(h.repo.updates, 1);
      expect(h.notif.created, 2);
      expect(find.text(_recorded2), findsOneWidget,
          reason: 'the outcome is still reported after leaving');
    });

    testWidgets('offline toggle: nothing is sent until the update is confirmed',
        (tester) async {
      final h = _Harness();
      h.repo.gate = Completer<void>(); // Firestore write pending (offline)
      await _openOfflineCard(tester, h);
      await tester.tap(_toggle);
      await _frames(tester);
      expect(h.notif.created, 0);
      await tester.tap(_toggle); // impatient second tap while offline
      await _frames(tester);
      expect(h.repo.updates, 1);
      h.repo.gate!.complete(); // back online
      await _frames(tester);
      expect(h.notif.created, 2);
    });

    testWidgets('W02-D3 partial: counts shown, no automatic or manual re-send',
        (tester) async {
      final h = _Harness(rejectFor: {'b'});
      await _openOfflineCard(tester, h);
      await tester.tap(_toggle);
      await _frames(tester);
      expect(h.notif.created, 1);
      expect(
        find.text('Promotion en ligne — notification enregistrée pour 1 sur '
            '2 abonnés. 1 non confirmée : pas de renvoi automatique, pour '
            'éviter les doublons.'),
        findsOneWidget,
      );
      expect(find.text('Réessayer'), findsNothing);
      expect(h.repo.updates, 1);
    });

    testWidgets('zero followers: published, told nobody to notify',
        (tester) async {
      final h = _Harness(followers: const []);
      await _openOfflineCard(tester, h);
      await tester.tap(_toggle);
      await _frames(tester);
      expect(h.repo.updates, 1);
      expect(
        find.text('Promotion en ligne — aucun abonné à notifier pour le moment.'),
        findsOneWidget,
      );
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('update rejected (permission denied): error shown, no sends',
        (tester) async {
      final h = _Harness(rejectUpdate: true);
      await _openOfflineCard(tester, h);
      await tester.tap(_toggle);
      await _frames(tester);
      expect(find.text('Modification refusée (permission-denied)'), findsOneWidget);
      expect(h.notif.created, 0);
    });
  });
}
