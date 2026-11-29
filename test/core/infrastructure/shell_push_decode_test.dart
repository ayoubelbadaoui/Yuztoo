import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/infrastructure/shell_link_source.dart';

void main() {
  ShellPush d(Map<String, dynamic>? m) => ShellPush.decode(m);

  test('promotion with id → shop + promo; without id → promos inbox', () {
    final p = d({
      'type': 'promotion_created',
      'merchant_id': 'm1',
      'promotion_id': 'p1'
    });
    expect(p, isA<PromotionPush>());
    expect((p as PromotionPush).promotionId, 'p1');
    final inbox =
        d({'type': 'PROMO', 'merchant_id': 'm1', 'notification_id': 'n1'});
    expect((inbox as PromotionInboxPush).notificationId, 'n1');
    // Promotion type without merchant: generic inbox.
    expect(d({'type': 'promotion'}), isA<InboxPush>());
  });

  test('loyalty family', () {
    expect(d({'type': 'bon_expiring'}), isA<BonPush>());
    expect(d({'type': 'bon_expired'}), isA<BonPush>());
    expect(
        d({'type': 'loyalty_passage_validated'}), isA<PassageValidatedPush>());
    final r = d({
      'type': 'loyalty_passage_request',
      'client_uid': ' c1 ',
      'merchant_id': ''
    });
    expect((r as PassageRequestPush).clientUid, 'c1');
    expect(r.merchantId, isNull);
    expect(d({'type': 'loyalty_reward'}), isA<LoyaltyPush>());
  });

  test('anything else → inbox, scrolled to the row when given', () {
    expect(
        (d({'type': 'auto', 'notification_id': 'n7'}) as InboxPush)
            .notificationId,
        'n7');
    expect((d(null) as InboxPush).notificationId, isNull);
    expect((d({}) as InboxPush).notificationId, isNull);
  });
}
