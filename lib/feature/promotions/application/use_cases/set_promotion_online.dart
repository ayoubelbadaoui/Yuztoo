import '../../../../core/domain/core/failure.dart';
import '../../../client_notification/application/promotion_delivery.dart';
import '../../../client_notification/application/use_cases/notify_followers_of_promotion.dart';
import '../../domain/entities/promotion.dart';
import 'update_promotion.dart';

/// The merchant whose followers receive the notification.
typedef PromotionPublisher = ({String id, String name});

/// Outcome of switching a promotion on or off.
sealed class PromotionToggleResult {
  const PromotionToggleResult();
}

/// The update was rejected; the promotion keeps its previous state.
final class PromotionToggleFailed extends PromotionToggleResult {
  const PromotionToggleFailed(this.failure);
  final AppFailure failure;
}

/// The promotion is now offline. Nobody is notified.
final class PromotionTakenOffline extends PromotionToggleResult {
  const PromotionTakenOffline(this.promotion);
  final Promotion promotion;
}

/// The promotion is online. Publication stands whatever [delivery] says.
final class PromotionPublished extends PromotionToggleResult {
  const PromotionPublished(this.promotion, this.delivery);
  final Promotion promotion;
  final PromotionDelivery delivery;
}

/// Switches a promotion online/offline and, when it goes online, asks its
/// followers to be notified — as one awaited workflow.
///
/// Every dependency is captured at construction, so the workflow finishes
/// even if the screen that started it is disposed mid-way. Publication is
/// never repeated because delivery failed: [notifyFollowers] re-runs delivery
/// alone, and only callers that checked [PromotionDelivery.canRetrySafely]
/// should use it.
class SetPromotionOnline {
  const SetPromotionOnline({
    required UpdatePromotion updatePromotion,
    required NotifyFollowersOfPromotion notifyFollowers,
    required Future<PromotionPublisher?> Function() resolvePublisher,
  })  : _update = updatePromotion,
        _notify = notifyFollowers,
        _resolvePublisher = resolvePublisher;

  final UpdatePromotion _update;
  final NotifyFollowersOfPromotion _notify;
  final Future<PromotionPublisher?> Function() _resolvePublisher;

  Future<PromotionToggleResult> call({
    required Promotion promotion,
    required bool isOnline,
    required String callerUid,
    String fallbackMerchantName = 'Votre commerce',
    void Function(Promotion updated)? onStateSaved,
  }) async {
    final updated = promotion.copyWith(isOnline: isOnline);
    final result = await _update(updated);
    if (result.isLeft) {
      return PromotionToggleFailed(result.fold((f) => f, (_) => null)!);
    }
    // Let the UI show the new state now; delivery can take a while.
    onStateSaved?.call(updated);
    if (!isOnline) return PromotionTakenOffline(updated);

    final delivery = await notifyFollowers(
      promotion: updated,
      callerUid: callerUid,
      fallbackMerchantName: fallbackMerchantName,
    );
    return PromotionPublished(updated, delivery);
  }

  /// Delivery only — never touches the promotion document.
  Future<PromotionDelivery> notifyFollowers({
    required Promotion promotion,
    required String callerUid,
    String fallbackMerchantName = 'Votre commerce',
  }) async {
    if (callerUid.isEmpty) {
      return const PromotionDeliveryNotAttempted(
          UnexpectedFailure(message: 'Session expirée — reconnectez-vous.'));
    }
    final PromotionPublisher? publisher;
    try {
      publisher = await _resolvePublisher();
    } catch (e, st) {
      return PromotionDeliveryNotAttempted(UnexpectedFailure(
          message: 'Commerce introuvable.', cause: e, stackTrace: st));
    }
    if (publisher == null) {
      return const PromotionDeliveryNotAttempted(
          UnexpectedFailure(message: 'Commerce introuvable.'));
    }
    return _notify(
      merchantId: publisher.id,
      merchantName:
          publisher.name.isNotEmpty ? publisher.name : fallbackMerchantName,
      promotion: promotion,
      callerUid: callerUid,
    );
  }
}
