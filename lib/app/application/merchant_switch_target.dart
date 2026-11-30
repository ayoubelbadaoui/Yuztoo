/// Where « Tableau de bord commerçant » / « Modifier mon profil commerçant »
/// lead for a signed-in client.
enum MerchantSwitchTarget {
  /// The user has a shop: open the merchant shell on it.
  storefront,

  /// No shop yet: create it first (merchant onboarding).
  onboarding,
}

/// Decides [MerchantSwitchTarget] from what could be read.
///
/// [ownsStore] is the result of reading the user's shops: `true`/`false` from
/// a successful read, `null` if it could not be read. The merchant ROLE alone
/// is not a shop: an account with `roles.merchant` but no shop used to open an
/// empty storefront (« Commerce introuvable. ») whose tabs still offered to
/// add promotions and partners.
///
/// When the read failed, keep the previous behaviour ([onboardingCompleted] or
/// [hasMerchantAccountFallback]) so a real merchant on a bad network is not
/// sent back through onboarding.
MerchantSwitchTarget decideMerchantSwitchTarget({
  required bool? ownsStore,
  required bool? onboardingCompleted,
  required bool hasMerchantAccountFallback,
}) {
  if (ownsStore == true) return MerchantSwitchTarget.storefront;
  if (ownsStore == false) return MerchantSwitchTarget.onboarding;
  return onboardingCompleted == true || hasMerchantAccountFallback
      ? MerchantSwitchTarget.storefront
      : MerchantSwitchTarget.onboarding;
}
