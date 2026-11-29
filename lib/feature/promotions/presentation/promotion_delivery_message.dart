import '../../client_notification/application/promotion_delivery.dart';

String _followers(int n) => n == 1 ? '1 abonné' : '$n abonnés';

/// Merchant-facing text for a [PromotionDelivery]. The promotion is online in
/// every case; only what is known about the notification is stated
/// ("enregistrée" = the in-app record exists — not that a phone received it).
String promotionDeliveryMessage(PromotionDelivery delivery) {
  return switch (delivery) {
    PromotionDeliveryRecorded(:final recorded) =>
      'Promotion en ligne — notification enregistrée pour ${_followers(recorded)}.',
    PromotionDeliveryNoRecipients(followerCount: 0) =>
      'Promotion en ligne — aucun abonné à notifier pour le moment.',
    PromotionDeliveryNoRecipients() =>
      'Promotion en ligne — aucun abonné ne correspond aux segments ciblés.',
    PromotionDeliveryAudienceUnavailable(gap: PromotionAudienceGap.segments) =>
      'Promotion en ligne, mais vos abonnés n\'ont pas été notifiés : '
          'segments clients indisponibles. Réessayez dans un instant.',
    PromotionDeliveryAudienceUnavailable() =>
      'Promotion en ligne, mais vos abonnés n\'ont pas été notifiés : '
          'liste des abonnés indisponible.',
    PromotionDeliveryNotAttempted(:final failure) =>
      'Promotion en ligne, mais vos abonnés n\'ont pas été notifiés : '
          '${failure.message}',
    PromotionDeliveryPartial(:final recorded, :final unconfirmed, :final eligible) =>
      'Promotion en ligne — notification enregistrée pour $recorded sur '
          '${_followers(eligible)}. $unconfirmed non confirmée'
          '${unconfirmed > 1 ? 's' : ''} : pas de renvoi automatique, '
          'pour éviter les doublons.',
  };
}
