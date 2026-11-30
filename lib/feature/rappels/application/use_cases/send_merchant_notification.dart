import '../../../../core/domain/core/either.dart';
import '../../../../core/domain/core/failure.dart';
import '../../../../core/domain/core/result.dart';
import '../../../../core/infrastructure/logger_service.dart';
import '../../../client_notification/domain/entities/client_notification.dart';
import '../../../client_notification/domain/promotion_segment_matching.dart';
import '../../../client_notification/domain/repositories/client_notification_repository.dart';
import '../../../followed_merchants/domain/repositories/followed_merchants_repository.dart';
import '../../../loyalty/domain/repositories/client_loyalty_repository.dart';
import '../../domain/entities/sent_notification.dart';
import '../../domain/repositories/i_sent_notification_repository.dart';

/// Sends a manual merchant notification to all (or targeted) followers.
///
/// Steps:
///   1. Resolve follower IDs, filtering by segment when audience is targeted.
///   2. Create `users/{clientId}/notifications/{id}` for each filtered follower
///      (Cloud Function `onNotificationCreated` sends the push).
///   3. Persist a `sent_notifications` record with the final count.
class SendMerchantNotification {
  const SendMerchantNotification({
    required FollowedMerchantsRepository followedRepo,
    required ClientNotificationRepository notificationRepo,
    required ISentNotificationRepository sentNotifRepo,
    required ClientLoyaltyRepository loyaltyRepo,
    required Future<bool> Function(String merchantId, String callerUid) isOwner,
  })  : _followedRepo = followedRepo,
        _notificationRepo = notificationRepo,
        _sentNotifRepo = sentNotifRepo,
        _loyaltyRepo = loyaltyRepo,
        _isOwner = isOwner;

  final FollowedMerchantsRepository _followedRepo;
  final ClientNotificationRepository _notificationRepo;
  final ISentNotificationRepository _sentNotifRepo;
  final ClientLoyaltyRepository _loyaltyRepo;

  /// Verifies that [callerUid] owns the merchant identified by [merchantId].
  final Future<bool> Function(String merchantId, String callerUid) _isOwner;

  Future<Result<int>> call({
    required String merchantId,
    required String merchantName,
    required String text,
    required String audience,
    List<String> segments = const [],
    required String callerUid,
  }) async {
    if (merchantId.isEmpty || text.trim().isEmpty) return const Right(0);

    // Ownership guard — prevents cross-merchant notification injection.
    if (callerUid.isEmpty || !(await _isOwner(merchantId, callerUid))) {
      LoggerService.logError(
        'SendMerchantNotification: ownership check failed — aborting',
        error: 'callerUid=$callerUid merchantId=$merchantId',
      );
      return const Left(UnexpectedFailure(
          message:
              'Vous n\'êtes pas autorisé à envoyer des notifications pour ce commerce.'));
    }

    // 1. Get all follower IDs. A failed lookup is a failure — never
    // « envoyée à 0 client »: nothing was checked, nothing is written.
    final followersResult = await _followedRepo.getFollowerIds(merchantId);
    if (followersResult.isLeft) {
      LoggerService.logError(
        'SendMerchantNotification: follower lookup failed — nothing sent',
        error: followersResult.fold((f) => f.message, (_) => ''),
        context: {'merchantId': merchantId},
      );
      return const Left(UnexpectedFailure(
          message: 'Liste des abonnés indisponible — notification non '
              'envoyée. Réessayez dans un instant.'));
    }
    var targetIds = followersResult.fold((_) => <String>[], (ids) => ids);
    if (targetIds.isEmpty) return const Right(0);

    // Apply segment filter when audience is targeted and segments are specified.
    if (audience == 'Certains clients' && segments.isNotEmpty) {
      // A failed segment read must not be taken as "no loyalty rows": every
      // follower would become 'nouveau' and the audience would widen.
      final segmentsResult = await _loyaltyRepo.getClientSegments(merchantId);
      if (segmentsResult.isLeft) {
        final failure = segmentsResult.fold((f) => f, (_) => null)!;
        LoggerService.logError(
          'SendMerchantNotification: segment lookup failed — nothing sent',
          error: failure.message,
          context: {'merchantId': merchantId, 'targets': segments},
        );
        return const Left(UnexpectedFailure(
            message: 'Segments clients indisponibles — notification non '
                'envoyée. Réessayez dans un instant.'));
      }
      final clientSegments =
          segmentsResult.fold((_) => const <String, String>{}, (m) => m);
      final beforeCount = targetIds.length;
      // Tally the segment distribution among current followers so a merchant
      // debugging "why didn't my Habitué notification reach client X" can see
      // whether X was even computed as 'habitue'. After a successful read,
      // followers without a loyalty doc (never visited) are 'nouveau'.
      final segDistribution = <String, int>{};
      targetIds = targetIds.where((id) {
        final seg = clientSegments[id] ?? 'nouveau';
        segDistribution.update(seg, (v) => v + 1, ifAbsent: () => 1);
        return promotionSegmentMatchesTarget(seg, segments);
      }).toList();
      LoggerService.logInfo(
        'Segment filter applied to merchant notification',
        context: <String, Object?>{
          'merchantId': merchantId,
          'targets': segments,
          'followersBeforeFilter': beforeCount,
          'followersAfterFilter': targetIds.length,
          'segmentDistribution': segDistribution,
        },
      );
    }
    if (targetIds.isEmpty) return const Right(0);

    // Reserve the history doc first so each inbox row can link back for
    // open-count analytics (Statistiques → ouvertures).
    final recordResult = await _sentNotifRepo.create(
      SentNotification(
        id: '',
        merchantId: merchantId,
        text: text.trim(),
        audience: audience,
        segments: segments,
        sentCount: 0,
        sentAt: DateTime.now(),
      ),
    );
    final sentRecordId = recordResult.fold((_) => null, (record) => record.id);

    // 2. Write one notification doc per targeted follower.
    int sent = 0;
    for (final clientId in targetIds) {
      final notif = ClientNotification(
        id: '',
        clientId: clientId,
        merchantId: merchantId,
        merchantName: merchantName,
        type: ClientNotificationType.auto,
        title: merchantName,
        body: text.trim(),
        isRead: false,
        createdAt: DateTime.now(),
        sentNotificationId: sentRecordId,
      );
      final result = await _notificationRepo.create(notif);
      result.fold((_) {}, (_) => sent++);
    }

    // 3. Finalize send record + update quota counter.
    if (sentRecordId != null) {
      await _sentNotifRepo.updateSentCount(merchantId, sentRecordId, sent);
    } else {
      await _sentNotifRepo.create(SentNotification(
        id: '',
        merchantId: merchantId,
        text: text.trim(),
        audience: audience,
        segments: segments,
        sentCount: sent,
        sentAt: DateTime.now(),
      ));
    }
    await _sentNotifRepo.incrementWeeklyNotifCount(merchantId);

    return Right(sent);
  }
}
