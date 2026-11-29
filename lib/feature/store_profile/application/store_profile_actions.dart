import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/core/failure.dart';
import '../../followed_merchants/application/use_cases/ensure_followed_and_set_heart_level.dart';
import '../../followed_merchants/application/use_cases/toggle_merchant_follow.dart';
import '../../storefront/application/profile_view_providers.dart';
import 'providers.dart';

/// Result of a follow / unfollow from the storefront.
sealed class FollowOutcome {
  const FollowOutcome();
}

final class FollowChanged extends FollowOutcome {
  const FollowChanged({required this.isFollowingNow});
  final bool isFollowingNow;
}

final class FollowFailed extends FollowOutcome {
  const FollowFailed(this.failure);
  final AppFailure failure;
}

/// Result of a heart-level save.
sealed class HeartOutcome {
  const HeartOutcome();
}

final class HeartSaved extends HeartOutcome {
  const HeartSaved();
}

final class HeartFailed extends HeartOutcome {
  const HeartFailed(this.failure);
  final AppFailure failure;
}

/// Durable storefront actions (W08 step 4): follow / unfollow, heart level,
/// profile view — and the cache invalidations that must follow each save.
///
/// UI concerns stay in the screen: optimistic hearts and the "latest heart
/// save wins" token, the local follower ±1, undo snackbar, welcome / guest
/// sheets, one-shot keys and navigation.
class StoreProfileActions {
  const StoreProfileActions({
    required ToggleMerchantFollow toggleFollow,
    required EnsureFollowedAndSetHeartLevel setHeartLevel,
    required Future<void> Function({
      required String merchantId,
      required String viewerId,
    }) recordProfileView,
    required void Function(ProviderOrFamily provider) invalidate,
  })  : _toggleFollow = toggleFollow,
        _setHeartLevel = setHeartLevel,
        _recordProfileView = recordProfileView,
        _invalidate = invalidate;

  final ToggleMerchantFollow _toggleFollow;
  final EnsureFollowedAndSetHeartLevel _setHeartLevel;
  final Future<void> Function({
    required String merchantId,
    required String viewerId,
  }) _recordProfileView;
  final void Function(ProviderOrFamily provider) _invalidate;

  /// Follows when [currentlyFollowing] is false, unfollows otherwise.
  Future<FollowOutcome> follow({
    required String viewerId,
    required String merchantId,
    required bool currentlyFollowing,
  }) async {
    final result = await _toggleFollow(
      userId: viewerId,
      merchantId: merchantId,
      currentlyFollowing: currentlyFollowing,
    );
    return result.fold(
      (failure) => FollowFailed(failure),
      (_) {
        _invalidate(followedMerchantIdsForCurrentUserProvider);
        _invalidate(followedMerchantHeartLevelsForCurrentUserProvider);
        _invalidate(clientHomeFeedProvider);
        _invalidate(discoveryMerchantsProvider);
        _invalidate(discoveryRecommendedMerchantsProvider);
        _invalidate(discoveryFollowedMerchantsProvider);
        _invalidate(storeFollowersCountProvider(merchantId));
        return FollowChanged(isFollowingNow: !currentlyFollowing);
      },
    );
  }

  /// Saves the heart level (also follows when not followed yet). Callers
  /// that may issue overlapping saves must ignore stale outcomes.
  Future<HeartOutcome> setHeart({
    required String viewerId,
    required String merchantId,
    required int level,
  }) async {
    final result = await _setHeartLevel(
      userId: viewerId,
      merchantId: merchantId,
      heartLevel: level,
    );
    return result.fold(
      (failure) => HeartFailed(failure),
      (_) => const HeartSaved(),
    );
  }

  /// Refreshes everything a confirmed heart save can change (it may have
  /// created a follow). Call only for the latest save.
  void refreshAfterHeartSave(String merchantId) {
    _invalidate(followedMerchantIdsForCurrentUserProvider);
    _invalidate(followedMerchantHeartLevelsForCurrentUserProvider);
    _invalidate(clientHomeFeedProvider);
    _invalidate(storeFollowersCountProvider(merchantId));
  }

  /// Fire-and-forget profile view (server is idempotent per viewer/day).
  Future<void> recordView({
    required String viewerId,
    required String merchantId,
  }) =>
      _recordProfileView(merchantId: merchantId, viewerId: viewerId);
}

final storeProfileActionsProvider = Provider<StoreProfileActions>((ref) {
  return StoreProfileActions(
    toggleFollow: ref.watch(toggleMerchantFollowProvider),
    setHeartLevel: ref.watch(ensureFollowedAndSetHeartLevelProvider),
    recordProfileView: ref.watch(recordProfileViewProvider),
    invalidate: ref.invalidate,
  );
});
