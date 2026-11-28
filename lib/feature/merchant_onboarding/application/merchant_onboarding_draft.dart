import 'onboarding_flow_provider.dart';

/// Merchant wizard progress saved on the device, so an app kill / phone
/// restart mid-onboarding resumes at the same step with everything already
/// entered (category, name, city, address, hours…). Cleared once the shop
/// is created.
class MerchantOnboardingDraft {
  const MerchantOnboardingDraft({
    required this.data,
    required this.step,
    required this.skipPersonalInfo,
  });

  final MerchantOnboardingData data;
  final int step;

  /// The step list differs with / without the owner-info + logo steps, so a
  /// step index is only meaningful for the same mode.
  final bool skipPersonalInfo;

  int resumeStep({required bool skipPersonalInfo, required int totalSteps}) {
    if (skipPersonalInfo != this.skipPersonalInfo) return 0;
    return step.clamp(0, totalSteps - 1);
  }
}

/// Device storage for the merchant wizard draft, one per account. Injected
/// through `merchantOnboardingDraftStoreProvider`; the SharedPreferences
/// adapter lives in `merchant_onboarding/infrastructure`. Never throws.
abstract interface class MerchantOnboardingDraftStore {
  Future<MerchantOnboardingDraft?> load(String uid);
  Future<void> save(String uid, MerchantOnboardingDraft draft);
  Future<void> clear(String uid);
}
