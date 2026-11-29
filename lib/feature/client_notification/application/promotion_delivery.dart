import '../../../core/domain/core/failure.dart';

/// What is actually known after asking followers to be notified of a
/// promotion.
///
/// "Recorded" means Firestore confirmed the in-app notification document for
/// that follower. The push itself is sent afterwards by the
/// `onNotificationCreated` Cloud Function; device receipt is never known here,
/// so no variant claims it.
sealed class PromotionDelivery {
  const PromotionDelivery();

  /// True only when nothing was written, so asking again cannot send anyone a
  /// duplicate.
  bool get canRetrySafely => false;
}

/// Delivery was not attempted (missing ids, caller not authenticated or not
/// the merchant's owner, or the merchant could not be resolved). Nothing was
/// written.
final class PromotionDeliveryNotAttempted extends PromotionDelivery {
  const PromotionDeliveryNotAttempted(this.failure);
  final AppFailure failure;

  @override
  bool get canRetrySafely => true;
}

/// Which part of the audience could not be read.
enum PromotionAudienceGap {
  /// The follower list.
  followers,

  /// The CRM segments a targeted promotion is filtered on.
  segments,
}

/// The audience could not be read (follower list, or the CRM segments of a
/// targeted promotion). Nothing was written; the audience is unknown, which
/// is different from an empty audience.
final class PromotionDeliveryAudienceUnavailable extends PromotionDelivery {
  const PromotionDeliveryAudienceUnavailable(this.failure,
      {this.gap = PromotionAudienceGap.followers});
  final AppFailure failure;
  final PromotionAudienceGap gap;

  @override
  bool get canRetrySafely => true;
}

/// The lookup succeeded and no follower is eligible: the merchant has no
/// followers, or none matches the targeted segments.
final class PromotionDeliveryNoRecipients extends PromotionDelivery {
  const PromotionDeliveryNoRecipients({required this.followerCount});

  /// Followers found before segment filtering (0 = no followers at all).
  final int followerCount;
}

/// Every eligible follower has a confirmed notification record.
final class PromotionDeliveryRecorded extends PromotionDelivery {
  const PromotionDeliveryRecorded(this.recorded);
  final int recorded;
}

/// Some records were confirmed and others were not. An unconfirmed record
/// either failed or has an unknown outcome, so it must not be re-sent
/// automatically: that could notify a follower twice.
final class PromotionDeliveryPartial extends PromotionDelivery {
  const PromotionDeliveryPartial({
    required this.recorded,
    required this.unconfirmed,
  });
  final int recorded;
  final int unconfirmed;

  int get eligible => recorded + unconfirmed;
}
