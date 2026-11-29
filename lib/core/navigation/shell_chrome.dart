// Shell chrome: system bar / background / SafeArea decisions per screen.
//
// Pure: the frame renders it, the shell State only supplies the current
// screen, whether the bottom nav shows and the session role.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme.dart';
import '../../types.dart';

/// Chrome of the shell frame for one screen.
@immutable
class ShellChrome {
  const ShellChrome({
    required this.scaffoldBackground,
    required this.statusBarColor,
    required this.overlayStyle,
    required this.screenHandlesSafeArea,
  });

  final Color scaffoldBackground;

  /// Painted behind the status bar (top inset strip).
  final Color statusBarColor;
  final SystemUiOverlayStyle overlayStyle;

  /// The screen applies its own SafeArea (auth, onboarding, storefront, …);
  /// the frame must not add a second one.
  final bool screenHandlesSafeArea;

  factory ShellChrome.of(
    ScreenId currentScreen, {
    required bool showBottomNav,
    required UserRole? role,
  }) {
    final isStorefront = currentScreen == ScreenId.merchantStorefront;
    const authBgDark =
        Color(0xFF0E2A44); // MerchantColors.bgMain – auth + discover pages
    final isAuthDarkScreen = currentScreen == ScreenId.splash ||
        currentScreen == ScreenId.roleSelection ||
        currentScreen == ScreenId.login ||
        currentScreen == ScreenId.signup ||
        currentScreen == ScreenId.otp ||
        currentScreen == ScreenId.clientOnboarding ||
        currentScreen == ScreenId.merchantProfileForm ||
        currentScreen == ScreenId.merchantOnboarding ||
        currentScreen == ScreenId.merchantSubcategorySelection ||
        currentScreen == ScreenId.merchantBenefits;

    // Screens whose topmost section/header is the app primary color (dark),
    // so the status bar should match that header for a seamless look.
    final hasPrimaryHeaderTop = currentScreen == ScreenId.clientHome ||
        currentScreen == ScreenId.clientProfile ||
        currentScreen == ScreenId.qrScanner ||
        currentScreen == ScreenId.loyalty;

    final isRappels = currentScreen == ScreenId.merchantRappels ||
        currentScreen == ScreenId.merchantNotificationsHub;
    final isPromotions = currentScreen == ScreenId.merchantPromotions;
    final isNotificationsAuto =
        currentScreen == ScreenId.merchantNotificationsAuto;
    final isMerchantProfile = currentScreen == ScreenId.merchantProfile;
    final isEFidelite = currentScreen == ScreenId.merchantEFidelite;
    final isAccountPrefs =
        currentScreen == ScreenId.merchantAccountPreferences ||
            currentScreen == ScreenId.merchantSecurity ||
            currentScreen == ScreenId.merchantDataPrivacy ||
            currentScreen == ScreenId.merchantProfileSummary ||
            currentScreen == ScreenId.merchantGratificationConfig ||
            currentScreen == ScreenId.merchantStorefrontLinks ||
            currentScreen == ScreenId.merchantStores;
    final isMerchantClients = currentScreen == ScreenId.merchantClients;
    final isClientProfile = currentScreen == ScreenId.clientProfile;
    final isClientHome = currentScreen == ScreenId.clientHome;
    final isDiscovery = currentScreen == ScreenId.discovery;
    final isQrScanner = currentScreen == ScreenId.qrScanner;
    final isStoreProfile = currentScreen == ScreenId.storeProfile;
    final isNotifications = currentScreen == ScreenId.notifications;
    final isDarkMerchantScreen = isRappels ||
        isPromotions ||
        isNotificationsAuto ||
        isMerchantProfile ||
        isEFidelite ||
        isAccountPrefs ||
        isMerchantClients;
    final isClientDarkScreen = isClientProfile ||
        isClientHome ||
        isDiscovery ||
        isQrScanner ||
        isStoreProfile ||
        isNotifications ||
        currentScreen == ScreenId.loyalty;
    final scaffoldBgColor = isStorefront
        ? const Color(0xFFFDFBF7) // Storefront background color
        : isDarkMerchantScreen
            ? const Color(0xFF0E2A44) // MerchantColors.bgMain
            : isClientDarkScreen
                ? const Color(
                    0xFF0E2A44) // MerchantColors.bgMain – client home, profile, discovery
                : (isAuthDarkScreen ? authBgDark : Colors.white);

    // Default rule: system bars follow the current background (and bottom nav if present).
    // IMPORTANT: Use AnnotatedRegion (not SystemChrome.setSystemUIOverlayStyle in build),
    // so screens that provide their own overlay style (e.g. OTP/Login dark screens)
    // are not overridden.
    final statusBarColor = isNotifications ||
            currentScreen == ScreenId.merchantGratificationConfig
        ? const Color(0xFF0B1F33) // MerchantColors.bgHeader (match dark header)
        : isAuthDarkScreen
            ? authBgDark
            : (isStorefront
                ? scaffoldBgColor
                : (hasPrimaryHeaderTop || isDiscovery || isStoreProfile
                    ? YColors.primary
                    : scaffoldBgColor));
    final systemNavBarColor = (showBottomNav && role == UserRole.merchant)
        ? const Color(0xFF0B1F33) // MerchantColors.bgHeader
        : (showBottomNav && role == UserRole.client)
            ? const Color(
                0xFF0B1F33) // same dark nav for client (no white square)
            : scaffoldBgColor;

    final statusIsLight = statusBarColor.computeLuminance() > 0.5;
    final navIsLight = systemNavBarColor.computeLuminance() > 0.5;

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: statusBarColor,
      statusBarIconBrightness:
          statusIsLight ? Brightness.dark : Brightness.light,
      // iOS: "brightness of the status bar" == brightness of the *background*
      statusBarBrightness: statusIsLight ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: systemNavBarColor,
      systemNavigationBarIconBrightness:
          navIsLight ? Brightness.dark : Brightness.light,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    );

    return ShellChrome(
      scaffoldBackground: scaffoldBgColor,
      statusBarColor: statusBarColor,
      overlayStyle: overlayStyle,
      screenHandlesSafeArea: handlesOwnSafeArea(currentScreen),
    );
  }

  /// Screens that already include their own SafeArea.
  static bool handlesOwnSafeArea(ScreenId currentScreen) =>
      currentScreen == ScreenId.roleSelection ||
      currentScreen == ScreenId.login ||
      currentScreen == ScreenId.signup ||
      currentScreen == ScreenId.otp ||
      currentScreen == ScreenId.clientOnboarding ||
      currentScreen == ScreenId.merchantProfileForm ||
      currentScreen == ScreenId.merchantOnboarding ||
      currentScreen == ScreenId.merchantSubcategorySelection ||
      currentScreen == ScreenId.merchantBenefits ||
      currentScreen == ScreenId.merchantStorefront ||
      currentScreen == ScreenId.merchantRappels ||
      currentScreen == ScreenId.merchantNotificationsHub ||
      currentScreen == ScreenId.merchantPromotions ||
      currentScreen == ScreenId.merchantNotificationsAuto ||
      currentScreen == ScreenId.merchantProfile ||
      currentScreen == ScreenId.merchantEFidelite ||
      currentScreen == ScreenId.merchantAccountPreferences ||
      currentScreen == ScreenId.merchantSecurity ||
      currentScreen == ScreenId.merchantDataPrivacy ||
      currentScreen == ScreenId.merchantProfileSummary ||
      currentScreen == ScreenId.merchantStorefrontEditProfile ||
      currentScreen == ScreenId.merchantPartners ||
      currentScreen == ScreenId.merchantClients ||
      currentScreen == ScreenId.clientProfile ||
      currentScreen == ScreenId.clientHome ||
      currentScreen == ScreenId.discovery ||
      currentScreen == ScreenId.qrScanner ||
      currentScreen == ScreenId.storeProfile ||
      currentScreen == ScreenId.notifications ||
      currentScreen == ScreenId.loyalty ||
      currentScreen == ScreenId.guestShell;
}
