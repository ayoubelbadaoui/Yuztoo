// Release-cleanup FOL-1: a failed follow-state read answered « not
// following ». Starting a passage then asked a follower to follow again, and
// re-following overwrote the follow (heart level reset) and counted a new
// « connected client » for the month. The failure now reaches the caller.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/infrastructure/firestore_followed_merchants_repository.dart';
import 'package:flutter_yuztoo/feature/loyalty/application/use_cases/ensure_client_follows_merchant.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/failures/ble_passage_failure.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/rappels/infrastructure/firestore_rappels_pending_client_repository.dart';

import '../../core/testing/flaky_firestore.dart';

void main() {
  late FakeFirebaseFirestore fake;
  late FlakyFirestore db;
  late FirestoreFollowedMerchantsRepository repo;
  final shop = Merchant(
      id: 'shop', ownerUid: 'shop', name: 'Shop', email: '', phone: '',
      city: 'Belfort', updatedAt: DateTime(2026));

  setUp(() async {
    fake = FakeFirebaseFirestore();
    await fake.collection('users').doc('c1').collection('followed_merchants')
        .doc('shop').set({'merchant_id': 'shop', 'heart_level': 2});
    db = FlakyFirestore(fake);
    repo = FirestoreFollowedMerchantsRepository(
      firestore: db,
      pendingClientRepo: FirestoreRappelsPendingClientRepository(firestore: db),
    );
  });

  test('FOL-1 failed read → failure, not « not following »', () async {
    db.failing.add('users/c1/followed_merchants/shop');
    final result = await repo.isFollowing('c1', 'shop');
    expect(result.isLeft, isTrue);
  });

  test('FOL-1 passage start: a follower is not asked to follow again', () async {
    db.failing.add('users/c1/followed_merchants/shop');
    final result = await EnsureClientFollowsMerchant(repo)(clientUid: 'c1', merchant: shop);
    result.fold(
      (f) => expect(f, isNot(isA<FollowRequiredFailure>())),
      (_) => fail('a failed read cannot confirm the follow'),
    );
  });

  test('control: readable follow → following', () async {
    final result = await repo.isFollowing('c1', 'shop');
    expect(result.fold((_) => null, (v) => v), isTrue);
  });
}
