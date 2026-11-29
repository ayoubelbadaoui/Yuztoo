import '../../../../core/domain/core/failure.dart';
import '../../../../core/infrastructure/logger_service.dart';
import '../../../followed_merchants/domain/repositories/followed_merchants_repository.dart';
import '../../../loyalty/domain/repositories/client_loyalty_repository.dart';
import '../../../promotions/domain/entities/promotion.dart';
import '../../domain/entities/client_notification.dart';
import '../../domain/promotion_segment_matching.dart';
import '../../domain/repositories/client_notification_repository.dart';
import '../promotion_delivery.dart';

/// Creates an in-app [ClientNotification] for every eligible follower of
/// [merchantId] and queues a push for each.
///
/// **Segment filtering (premium promotions only):**
/// When [Promotion.selectedClientType] is [ClientType.premium] and
/// [Promotion.targetSegments] is non-empty, only followers whose CRM segment
/// (from `loyalty_clients`) matches one of the target values receive the
/// notification.
///
/// The promo UI exposes: `'vip'`, `'soutien'`, `'habitue'`.
/// The loyalty engine produces: `'vip'`, `'habitue'`, `'nouveau'`, `'inactif'`.
/// `'soutien'` is intentionally mapped to both `'vip'` and `'habitue'`
/// (active regulars with ≥ 3 passages).
///
/// Segment lookup mirrors [SendMerchantNotification]: after a successful
/// read, followers without a loyalty row are treated as `'nouveau'`. A failed
/// segment read stops delivery ([PromotionAudienceGap.segments]) — it is
/// never taken as "no loyalty rows", which would widen the audience.
///
/// Returns a [PromotionDelivery] that separates a failed audience lookup
/// (nothing written) from a genuinely empty audience, and a fully recorded
/// fan-out from a partial one. Nothing is retried automatically.
class NotifyFollowersOfPromotion {
  const NotifyFollowersOfPromotion({
    required FollowedMerchantsRepository followedRepo,
    required ClientNotificationRepository notificationRepo,
    required ClientLoyaltyRepository loyaltyRepo,
    required Future<bool> Function(String merchantId, String callerUid) isOwner,
  })  : _followedRepo = followedRepo,
        _notificationRepo = notificationRepo,
        _loyaltyRepo = loyaltyRepo,
        _isOwner = isOwner;

  final FollowedMerchantsRepository _followedRepo;
  final ClientNotificationRepository _notificationRepo;
  final ClientLoyaltyRepository _loyaltyRepo;
  /// Verifies that [callerUid] owns the merchant identified by [merchantId].
  final Future<bool> Function(String merchantId, String callerUid) _isOwner;

  Future<PromotionDelivery> call({
    required String merchantId,
    required String merchantName,
    required Promotion promotion,
    required String callerUid,
  }) async {
    if (merchantId.isEmpty || promotion.id.isEmpty) {
      return const PromotionDeliveryNotAttempted(UnexpectedFailure(
          message: 'Commerce ou promotion introuvable.'));
    }

    // Ownership guard — blocks cross-promotion (a merchant targeting another
    // merchant's followers). An empty callerUid means the caller is not
    // authenticated; we reject silently rather than crashing.
    if (callerUid.isEmpty || !(await _isOwner(merchantId, callerUid))) {
      LoggerService.logError(
        'NotifyFollowersOfPromotion: ownership check failed — aborting',
        error: 'callerUid=$callerUid merchantId=$merchantId',
      );
      return const PromotionDeliveryNotAttempted(UnexpectedFailure(
          message: 'Vous n\'êtes pas autorisé à envoyer des notifications pour ce commerce.'));
    }

    // 1. Resolve all follower IDs.
    //    A failed lookup is NOT an empty audience: report it, write nothing.
    final followersResult = await _followedRepo.getFollowerIds(merchantId);
    if (followersResult.isLeft) {
      final failure = followersResult.fold((f) => f, (_) => null)!;
      LoggerService.logError(
        'Follower lookup failed — promotion notification not sent',
        error: failure.message,
        context: {'merchantId': merchantId, 'promotionId': promotion.id},
      );
      return PromotionDeliveryAudienceUnavailable(failure);
    }
    final followerIds = followersResult.fold((_) => <String>[], (ids) => ids);
    var targetIds = followerIds;

    if (targetIds.isEmpty) {
      LoggerService.logInfo(
        'No followers to notify for promotion',
        context: {'merchantId': merchantId, 'promotionId': promotion.id},
      );
      return const PromotionDeliveryNoRecipients(followerCount: 0);
    }

    // 2. Apply segment filter for premium promotions with explicit targets.
    //    gratuit and payant promotions broadcast to all followers.
    final mustFilter = promotion.selectedClientType == ClientType.premium &&
        promotion.targetSegments.isNotEmpty;

    if (mustFilter) {
      final segmentsResult = await _loyaltyRepo.getClientSegments(merchantId);
      if (segmentsResult.isLeft) {
        final failure = segmentsResult.fold((f) => f, (_) => null)!;
        LoggerService.logError(
          'Segment lookup failed — targeted promotion notification not sent',
          error: failure.message,
          context: {'merchantId': merchantId, 'promotionId': promotion.id},
        );
        return PromotionDeliveryAudienceUnavailable(failure,
            gap: PromotionAudienceGap.segments);
      }
      final clientSegments =
          segmentsResult.fold((_) => const <String, String>{}, (m) => m);
      final beforeCount = targetIds.length;
      final segDistribution = <String, int>{};
      targetIds = targetIds.where((id) {
        // Read succeeded: no loyalty doc → 'nouveau' (never visited).
        final seg = clientSegments[id] ?? 'nouveau';
        segDistribution.update(seg, (v) => v + 1, ifAbsent: () => 1);
        return promotionSegmentMatchesTarget(seg, promotion.targetSegments);
      }).toList();
      LoggerService.logInfo(
        'Segment filter applied to promotion notification',
        context: <String, Object?>{
          'merchantId': merchantId,
          'promotionId': promotion.id,
          'targetSegments': promotion.targetSegments,
          'followersBeforeFilter': beforeCount,
          'followersAfterFilter': targetIds.length,
          'segmentDistribution': segDistribution,
          'loyaltyRowsLoaded': clientSegments.length,
        },
      );
    }

    if (targetIds.isEmpty) {
      LoggerService.logInfo(
        'No followers match targeted segments — skipping promotion notification',
        context: {
          'merchantId': merchantId,
          'promotionId': promotion.id,
          'targetSegments': promotion.targetSegments,
        },
      );
      return PromotionDeliveryNoRecipients(followerCount: followerIds.length);
    }

    // 3. Write one notification doc per targeted follower.
    //    Cloud Function `onNotificationCreated` delivers the FCM push.
    //    A record counts only once Firestore confirms it; anything else is
    //    "unconfirmed" (failed or unknown) and is never re-sent here.
    var recorded = 0;
    var unconfirmed = 0;
    for (final clientId in targetIds) {
      final notification = ClientNotification(
        id: '',
        clientId: clientId,
        merchantId: merchantId,
        merchantName: merchantName,
        type: ClientNotificationType.promotion,
        title: 'Nouvelle promotion',
        body: '$merchantName\u202f: ${promotion.title}',
        isRead: false,
        createdAt: DateTime.now(),
        promotionId: promotion.id,
      );
      final result = await _notificationRepo.create(notification);
      result.fold(
        (f) {
          unconfirmed++;
          LoggerService.logError(
            'Failed to notify follower of promotion',
            error: f.message,
            context: {'clientId': clientId, 'promotionId': promotion.id},
          );
        },
        (_) => recorded++,
      );
    }

    LoggerService.logInfo(
      'Promotion notifications sent',
      context: {
        'merchantId': merchantId,
        'promotionId': promotion.id,
        'recorded': recorded,
        'unconfirmed': unconfirmed,
        'eligible': targetIds.length,
        'totalFollowers': followerIds.length,
        'segments': promotion.targetSegments,
      },
    );

    return unconfirmed == 0
        ? PromotionDeliveryRecorded(recorded)
        : PromotionDeliveryPartial(recorded: recorded, unconfirmed: unconfirmed);
  }
}
