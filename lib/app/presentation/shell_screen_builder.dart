// App composition: the screen the shell shows for each ScreenId.
//
// Exhaustive over ScreenId (a new destination does not compile until it is
// built here and given a policy in core/navigation/shell_navigation_policy).
// Pure construction: every interaction goes through a named
// [ShellScreenHost] operation; this file holds no navigation state.
import 'package:flutter/material.dart';

import '../../feature/auth/login/application/screens.dart';
import '../../feature/auth/signup/application/screens.dart';
import '../../feature/client_home/application/screens.dart';
import '../../feature/client_list/application/screens.dart';
import '../../feature/client_onboarding/application/screens.dart';
import '../../feature/discovery/application/screens.dart';
import '../../feature/e_fidelite/application/screens.dart';
import '../../feature/guest/presentation/guest_shell.dart';
import '../../feature/loyalty/application/screens.dart';
import '../../feature/merchant/application/screens.dart';
import '../../feature/merchant_notifications/presentation/merchant_notifications_hub_screen.dart';
import '../../feature/merchant_onboarding/application/screens.dart';
import '../../feature/merchant_partners/presentation/merchant_partners_screen.dart';
import '../../feature/merchant_qr/application/screens.dart';
import '../../feature/merchant_settings/application/screens.dart';
import '../../feature/merchant_stats/application/screens.dart';
import '../../feature/messages/application/screens.dart';
import '../../feature/notifications/application/screens.dart';
import '../../feature/organization/application/screens.dart';
import '../../feature/profile/application/screens.dart';
import '../../feature/promotions/application/screens.dart';
import '../../feature/qr_scanner/application/screens.dart';
import '../../feature/rappels/application/screens.dart';
import '../../feature/role_selection/application/screens.dart';
import '../../feature/splash/application/screens.dart';
import '../../feature/store_profile/application/screens.dart';
import '../../feature/storefront/application/screens.dart';
import '../../feature/storefront/presentation/storefront_edit_profile_screen.dart';
import '../../feature/yuztoo_contact/presentation/yuztoo_contact_screen.dart';
import '../../types.dart';

/// Signup → OTP hand-off values held by the shell.
@immutable
class ShellOtpArgs {
  const ShellOtpArgs({
    this.userId,
    this.phone,
    this.verificationId,
    this.email,
    this.password,
    this.unavailableMessage,
  });

  final String? userId;
  final String? phone;
  final String? verificationId;
  final String? email;
  final String? password;
  final String? unavailableMessage;
}

/// Operations the shell's screens trigger. Implemented by the shell State:
/// each one is a complete navigation / session step.
abstract interface class ShellScreenHost {
  // ── shared navigation ────────────────────────────────────────────────────
  /// Legacy string command (`'promotions'`, `'switch-to-client'`, …).
  void navigate(String command);
  void pushNested(ScreenId screen);
  void backFromNested();
  void backToBase();
  void openNotifications();
  void openStore(String merchantId, {String? promotionId});
  void openStorefrontRoot();
  void openDiscoveryTab();
  void openLoyaltyBenefitsFromNotification();
  void switchToClient();
  void switchToMerchant();

  // ── welcome / guest ──────────────────────────────────────────────────────
  void selectRole(UserRole role);
  void rememberRole(UserRole role);
  void openLoginAs(UserRole role);
  void openSignupAs(UserRole role);
  void openGuestDiscover();
  void openGuestScanner();
  void leaveGuestShell();
  void signUpFromGuest();
  void signInFromGuest();

  // ── auth flow ────────────────────────────────────────────────────────────
  void backToRoleSelection();
  void backToLogin();
  void backFromSignup();
  void signupFromLogin();
  void openOAuthCompletion({required ScreenId returnTo});
  void openOtp(SignupOtpNavigation data);
  void otpResent(String verificationId);
  void oauthCompletionCancelled();
  void routeAfterOtpSignup();
  void routeAfterOAuthSignIn();

  // ── onboarding ───────────────────────────────────────────────────────────
  void showOnboardingStep(ScreenId step);
  void merchantOnboardingBack();
  void merchantBenefitsBack();
  void merchantBenefitsNext();
  void clientOnboardingDone();
  void merchantProfileFormBack();
  void merchantProfileFormDone();

  // ── store / scanner ──────────────────────────────────────────────────────
  void backFromDiscovery();
  void backFromScanner();
  void vitrineScanned(String merchantId);
  void requestLoginFromStore();

  // ── account ──────────────────────────────────────────────────────────────
  void accountDeleted();
}

/// Builds the screen for [screen].
Widget buildShellScreen(
  BuildContext context, {
  required ScreenId screen,
  required ShellScreenHost host,
  required UserRole? role,
  required bool isDualProfile,
  required ShellOtpArgs otp,
}) {
  switch (screen) {
    case ScreenId.splash:
      // Splash is a pure loading surface; routing is driven by AuthState.
      return const SplashScreen();
    case ScreenId.roleSelection:
      return RoleSelectionScreen(
        onSelectRole: host.selectRole,
        initialRole: role,
        // Update role without navigating (just preserve selection).
        onRoleChanged: host.rememberRole,
        // « Se connecter ».
        onLogin: host.openLoginAs,
        onSignup: host.openSignupAs,
        onGuestDiscover: host.openGuestDiscover,
        // Scanner without an account; back returns to role selection.
        onScanQr: host.openGuestScanner,
      );
    case ScreenId.merchantOnboarding:
      return MerchantOnboardingScreen(
        onBack: host.merchantOnboardingBack,
        onNext: () =>
            host.showOnboardingStep(ScreenId.merchantSubcategorySelection),
      );
    case ScreenId.merchantSubcategorySelection:
      return SubcategorySelectionScreen(
        onBack: () => host.showOnboardingStep(ScreenId.merchantOnboarding),
        onNext: () => host.showOnboardingStep(ScreenId.merchantBenefits),
      );
    case ScreenId.merchantBenefits:
      return MerchantBenefitsScreen(
        onBack: host.merchantBenefitsBack,
        onNext: host.merchantBenefitsNext,
      );
    case ScreenId.login:
      return LoginScreen(
        role: role ?? UserRole.client,
        onBack: host.backToRoleSelection,
        onSignup: host.signupFromLogin,
        onNavigateToOAuthCompletion: () =>
            host.openOAuthCompletion(returnTo: ScreenId.login),
      );
    case ScreenId.signup:
      return SignupScreen(
        role: role ?? UserRole.client,
        onBack: host.backFromSignup,
        onNavigateToOtp: host.openOtp,
        onNavigateToOAuthCompletion: () =>
            host.openOAuthCompletion(returnTo: ScreenId.signup),
        onSignupComplete: host.routeAfterOtpSignup,
      );
    case ScreenId.oauthCompletion:
      return OAuthCompletionScreen(
        role: role ?? UserRole.client,
        // Cancel: the controller already signed the OAuth user out; return
        // to whichever screen invoked the flow.
        onCancelled: host.oauthCompletionCancelled,
        // Profile was created — route explicitly (same pattern as OTP
        // signup) so Firestore lag cannot sign the user out.
        onCompleted: host.routeAfterOAuthSignIn,
      );
    case ScreenId.otp:
      return OTPScreen(
        onBack: host.backToLogin,
        onSignupComplete: host.routeAfterOtpSignup,
        userId: otp.userId ?? '',
        phone: otp.phone ?? '',
        verificationId: otp.verificationId,
        email: otp.email ?? '',
        password: otp.password ?? '',
        role: role ?? UserRole.client,
        otpUnavailableMessage: otp.unavailableMessage,
        onResend: host.otpResent,
      );
    case ScreenId.clientOnboarding:
      return ClientOnboardingScreen(onComplete: host.clientOnboardingDone);
    case ScreenId.clientHome:
      return ClientHomeScreen(
        onNavigate: host.navigate,
        isDualProfile: isDualProfile,
        onStoreSelect: host.openStore,
        onPromotionSelect: (merchantId, promotionId) =>
            host.openStore(merchantId, promotionId: promotionId),
      );
    case ScreenId.guestShell:
      return GuestShellScreen(
        onBack: host.leaveGuestShell,
        onStoreSelect: host.openStore,
        onSignUp: host.signUpFromGuest,
        onSignIn: host.signInFromGuest,
      );
    case ScreenId.discovery:
      return DiscoveryScreen(
        onBack: host.backFromDiscovery,
        onNotifications: host.openNotifications,
        isDualProfile: isDualProfile,
        onStoreSelect: host.openStore,
      );
    case ScreenId.qrScanner:
      return QRScannerScreen(
        onBack: host.backFromScanner,
        onVitrineMerchantFound: host.vitrineScanned,
      );
    case ScreenId.loyalty:
      return LoyaltyCardsScreen(
        onBack: host.backFromNested,
        onNotifications: host.openNotifications,
        // Scan-only passage validation: the FAB opens the QR/NFC scanner
        // (which routes through the vitrine scan funnel).
        onScan: () => host.navigate('qr-scanner'),
        onSwitchToMerchant: isDualProfile ? host.switchToMerchant : null,
        onStoreTap: host.openStore,
      );
    case ScreenId.storeProfile:
      return StoreProfileScreen(
        onBack: host.backFromNested,
        onNotifications: host.openNotifications,
        onMessage: () => host.pushNested(ScreenId.messages),
        onReserve: host.backToBase,
        onRequestLogin: host.requestLoginFromStore,
      );
    case ScreenId.notifications:
      return NotificationsScreen(
        onBack: host.backToBase,
        onMerchantTap: (merchantId) {
          if (merchantId.isEmpty) {
            host.openDiscoveryTab(); // empty-state « Découvrir » button
          } else {
            host.openStore(merchantId);
          }
        },
        // Opens the storefront directly into the promotion detail sheet.
        onPromotionTap: (merchantId, promotionId) =>
            host.openStore(merchantId, promotionId: promotionId),
        // Bon / loyalty rows land on Mes avantages (with dual-profile role
        // switch when needed).
        onBonTap: host.openLoyaltyBenefitsFromNotification,
      );
    case ScreenId.messages:
      return MessagesScreen(
        role: role ?? UserRole.client,
        onBack: host.backFromNested,
        onConversationSelect: () {},
      );
    case ScreenId.clientProfile:
      return ClientProfileScreen(
        onBack: host.backToBase,
        isDualProfile: isDualProfile,
        onCreateProAccount: () {
          // PersonalInformationScreen is pushed on the root navigator on top
          // of the shell; pop down to the shell's root route first or it
          // hides the merchant onboarding screens.
          Navigator.of(context).popUntil((route) => route.isFirst);
          host.switchToMerchant();
        },
        onNavigate: host.navigate,
      );
    case ScreenId.merchantClients:
      return ClientListScreen(
        onBack: host.backToBase,
        onClientSelect: () {},
        isDualProfile: isDualProfile,
        onSwitchRole: () => host.navigate('switch-to-client'),
        onShowQr: () => host.navigate('qr-code'),
        onNavigate: host.navigate,
      );
    case ScreenId.merchantPromotions:
      return PromotionsManagementScreen(
        onNavigate: host.navigate,
        onBack: host.backToBase,
      );
    case ScreenId.merchantQr:
      return MerchantQRCodeScreen(onBack: host.backFromNested);
    case ScreenId.merchantMessages:
      return MessagesScreen(
        role: role ?? UserRole.merchant,
        onBack: host.backFromNested,
        onConversationSelect: () {},
      );
    case ScreenId.merchantProfile:
      return MerchantSettingsScreen(
        onNavigate: host.navigate,
        onBack: host.backToBase,
      );
    case ScreenId.merchantEFidelite:
      return EFideliteScreen(onBack: host.backFromNested);
    case ScreenId.merchantAccountPreferences:
      // « Préférences du compte pro » opens the personal-info edit screen
      // directly. A merchant here is offered a client carnet (the other
      // role), not a pro account they already have.
      return PersonalInformationScreen(
        onBack: host.backFromNested,
        isDualProfile: isDualProfile,
        createOtherRoleLabel: 'Créer un carnet Yuztoo',
        onCreateProAccount: host.switchToClient,
        onOpenYuztooPage: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const YuztooContactScreen(),
          ),
        ),
      );
    case ScreenId.merchantSecurity:
      return IdentificationSecurityScreen(
        onBack: host.backFromNested,
        onAccountDeleted: host.accountDeleted,
      );
    case ScreenId.merchantDataPrivacy:
      return DataPrivacyScreen(
        onBack: host.backFromNested,
        onAccountDeleted: host.accountDeleted,
      );
    case ScreenId.merchantProfileSummary:
      return MerchantProfileSummaryScreen(
        onBack: host.backFromNested,
        onNavigate: host.navigate,
      );
    case ScreenId.merchantIdentityEdit:
      return MerchantIdentityEditScreen(onBack: host.backFromNested);
    case ScreenId.merchantStorefrontEditProfile:
      return StorefrontEditProfileScreen(onBack: host.backFromNested);
    case ScreenId.merchantStats:
      return MerchantStatsScreen(onBack: host.backFromNested);
    case ScreenId.merchantStorefront:
      return StorefrontScreen(
        onNavigate: host.navigate,
        isDualProfile: isDualProfile,
      );
    case ScreenId.merchantProfileForm:
      return MerchantProfileFormScreen(
        // A dual-profile user already completed client onboarding — skip
        // the personal-info steps (owner name, DOB, logo).
        skipPersonalInfo: isDualProfile,
        onBack: host.merchantProfileFormBack,
        onComplete: host.merchantProfileFormDone,
      );
    case ScreenId.merchantRappels:
      return RappelsScreen(
        onNavigate: host.navigate,
        onBack: host.backToBase,
      );
    case ScreenId.merchantNotificationsHub:
      return MerchantNotificationsHubScreen(
        onBack: host.backFromNested,
        onNavigate: host.navigate,
        isDualProfile: isDualProfile,
      );
    case ScreenId.merchantNotificationsAuto:
      return NotificationsAutoScreen(onBack: host.backFromNested);
    case ScreenId.merchantPartners:
      return MerchantPartnersScreen(onBack: host.backFromNested);
    case ScreenId.merchantScheduledNotifications:
      return ScheduledNotificationsScreen(onBack: host.backFromNested);
    case ScreenId.merchantGratificationConfig:
      return ClientGratificationConfigScreen(onBack: host.backFromNested);
    case ScreenId.merchantStorefrontLinks:
      return MerchantStorefrontLinksScreen(onBack: host.backFromNested);
    case ScreenId.merchantStores:
      if (!kMultiStoreEnabled) return const SizedBox.shrink();
      return StoresScreen(
        onBack: host.backFromNested,
        onOpenVitrine: host.openStorefrontRoot,
      );
  }
}
