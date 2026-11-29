import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/core/result.dart';
import '../../profile/application/user_safety_providers.dart';
import '../../profile/domain/repositories/user_safety_repository.dart';

/// Block / unblock / report a merchant from its storefront (W08 step 2).
/// Business calls only; confirmation dialogs, snackbars and navigation stay
/// in the screen.
class StoreSafetyActions {
  const StoreSafetyActions(this._repository);

  final UserSafetyRepository _repository;

  Future<Result<Unit>> block({
    required String viewerId,
    required String merchantId,
  }) =>
      _repository.blockMerchant(userId: viewerId, merchantId: merchantId);

  Future<Result<Unit>> unblock({
    required String viewerId,
    required String merchantId,
  }) =>
      _repository.unblockMerchant(userId: viewerId, merchantId: merchantId);

  Future<Result<Unit>> report({
    required String reporterUid,
    required String merchantId,
    required ReportReason reason,
    required String message,
  }) =>
      _repository.submitReport(
        reporterUid: reporterUid,
        targetType: ReportTargetType.merchant,
        targetId: merchantId,
        reason: reason,
        message: message,
      );
}

final storeSafetyActionsProvider = Provider<StoreSafetyActions>(
  (ref) => StoreSafetyActions(ref.watch(userSafetyRepositoryProvider)),
);
