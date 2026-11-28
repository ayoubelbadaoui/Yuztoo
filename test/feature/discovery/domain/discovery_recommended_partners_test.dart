import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/discovery/domain/discovery_recommended_partners.dart';

void main() {
  group('shouldIncludeInDiscoveryRecommendations', () {
    const userId = 'client-1';
    const followed = {'lkhobz-id'};
    const blocked = <String>{};

    test('includes partner not already followed', () {
      expect(
        shouldIncludeInDiscoveryRecommendations(
          partnerMerchantId: 'imigo-id',
          currentUserId: userId,
          followedMerchantIds: followed,
          blockedMerchantIds: blocked,
        ),
        isTrue,
      );
    });

    test('excludes merchants the client already follows', () {
      expect(
        shouldIncludeInDiscoveryRecommendations(
          partnerMerchantId: 'lkhobz-id',
          currentUserId: userId,
          followedMerchantIds: followed,
          blockedMerchantIds: blocked,
        ),
        isFalse,
      );
    });

    test('excludes self and blocked', () {
      expect(
        shouldIncludeInDiscoveryRecommendations(
          partnerMerchantId: 'client-1',
          currentUserId: userId,
          followedMerchantIds: followed,
          blockedMerchantIds: blocked,
        ),
        isFalse,
      );
      expect(
        shouldIncludeInDiscoveryRecommendations(
          partnerMerchantId: 'blocked-id',
          currentUserId: userId,
          followedMerchantIds: followed,
          blockedMerchantIds: {'blocked-id'},
        ),
        isFalse,
      );
    });
  });
}
