// Shell navigation policy: bottom-nav visibility, edge swipe, system back,
// tab targets and the legacy string commands, as pure decisions.
//
// The shell State owns the navigation state (base screen, nested stack,
// active tab, role) and applies these decisions; nothing here touches
// widgets, providers or storage.
import 'package:flutter/foundation.dart';

import '../../types.dart';

/// What the shell shows right now.
@immutable
class ShellNavState {
  const ShellNavState({
    required this.authScreen,
    required this.nestedStack,
    required this.role,
    required this.isAuthenticated,
  });

  /// Base screen; null while auth is loading.
  final ScreenId? authScreen;
  final List<ScreenId> nestedStack;
  final UserRole? role;
  final bool isAuthenticated;

  ScreenId? get nestedScreen => nestedStack.isEmpty ? null : nestedStack.last;
  ScreenId? get currentScreen => nestedScreen ?? authScreen;
}

/// What a system back (Android back, iOS swipe, edge swipe) does.
sealed class ShellBackDecision {
  const ShellBackDecision();
}

/// Pop one nested level: back to the page that opened it.
final class PopNestedScreen extends ShellBackDecision {
  const PopNestedScreen();
}

/// Back to the screen signup was opened from.
final class BackFromSignup extends ShellBackDecision {
  const BackFromSignup();
}

/// Merchant benefits → subcategories or category (catalog dependent).
final class BackFromMerchantBenefits extends ShellBackDecision {
  const BackFromMerchantBenefits();
}

/// Replace the base screen.
final class GoToScreen extends ShellBackDecision {
  const GoToScreen(
    this.screen, {
    this.clearNested = false,
    this.resetRole = false,
    this.activeTab,
  });

  final ScreenId screen;
  final bool clearNested;

  /// Unauthenticated exits back to role selection drop the chosen role.
  final bool resetRole;
  final String? activeTab;

  @override
  bool operator ==(Object other) =>
      other is GoToScreen &&
      other.screen == screen &&
      other.clearNested == clearNested &&
      other.resetRole == resetRole &&
      other.activeTab == activeTab;

  @override
  int get hashCode => Object.hash(screen, clearNested, resetRole, activeTab);

  @override
  String toString() =>
      'GoToScreen($screen, clearNested: $clearNested, resetRole: $resetRole, '
      'activeTab: $activeTab)';
}

/// Stay: a root screen, or a screen that handles back itself. The app is
/// never exited.
final class StayOnScreen extends ShellBackDecision {
  const StayOnScreen();
}

abstract final class ShellNavigationPolicy {
  /// Screens that show the role's bottom navigation bar.
  static const Set<ScreenId> bottomNavScreens = {
    ScreenId.clientHome,
    ScreenId.discovery,
    ScreenId.notifications,
    ScreenId.loyalty,
    ScreenId.clientProfile,
    ScreenId.merchantClients,
    ScreenId.merchantStorefront,
    ScreenId.merchantRappels,
    ScreenId.merchantPromotions,
    ScreenId.merchantMessages,
    ScreenId.merchantProfile,
  };

  static bool showBottomNav(ShellNavState s) {
    final currentScreen = s.currentScreen;
    if (s.role == null || currentScreen == null) return false;
    if (!bottomNavScreens.contains(currentScreen)) return false;
    // Merchant browsing discovery grid (guest): no bottom nav — not a merchant tab.
    if (s.role == UserRole.merchant && currentScreen == ScreenId.discovery) {
      return false;
    }
    return true;
  }

  /// Whether left-edge swipe-back is active. Mirrors the screens where
  /// [systemBack] actually navigates.
  static bool canEdgeSwipeBack(ShellNavState s) {
    if (s.nestedScreen != null) return true;
    final screen = s.authScreen;
    if (screen == null) return false;
    return switch (screen) {
      ScreenId.login ||
      ScreenId.signup ||
      ScreenId.otp ||
      ScreenId.merchantOnboarding ||
      ScreenId.merchantSubcategorySelection ||
      ScreenId.merchantBenefits ||
      ScreenId.guestShell ||
      ScreenId.qrScanner =>
        true,
      // Onboarding wizards own their own step-back + edge swipe.
      ScreenId.splash ||
      ScreenId.roleSelection ||
      ScreenId.clientOnboarding ||
      ScreenId.merchantProfileForm ||
      ScreenId.clientHome ||
      ScreenId.merchantStorefront ||
      ScreenId.oauthCompletion =>
        false,
      // Non-root tab screens: system back jumps to home / storefront.
      ScreenId.discovery ||
      ScreenId.loyalty ||
      ScreenId.storeProfile ||
      ScreenId.notifications ||
      ScreenId.messages ||
      ScreenId.clientProfile ||
      ScreenId.merchantClients ||
      ScreenId.merchantPromotions ||
      ScreenId.merchantQr ||
      ScreenId.merchantMessages ||
      ScreenId.merchantProfile ||
      ScreenId.merchantStats ||
      ScreenId.merchantRappels ||
      ScreenId.merchantNotificationsAuto ||
      ScreenId.merchantNotificationsHub ||
      ScreenId.merchantPartners ||
      ScreenId.merchantScheduledNotifications ||
      ScreenId.merchantEFidelite ||
      ScreenId.merchantGratificationConfig ||
      ScreenId.merchantStorefrontLinks ||
      ScreenId.merchantStores ||
      ScreenId.merchantAccountPreferences ||
      ScreenId.merchantSecurity ||
      ScreenId.merchantDataPrivacy ||
      ScreenId.merchantProfileSummary ||
      ScreenId.merchantStorefrontEditProfile ||
      ScreenId.merchantIdentityEdit =>
        true,
    };
  }

  /// Android back button / iOS swipe-back. Never exits the app.
  static ShellBackDecision systemBack(ShellNavState s) {
    // 1) Nested sub-screen: pop ONE level (previous sub-page, or the base
    //    tab once the stack empties) — never a forced jump to the root.
    if (s.nestedScreen != null) return const PopNestedScreen();

    final currentScreen = s.currentScreen;
    switch (currentScreen) {
      // 2) Auth flow – back through the auth screens.
      case ScreenId.login:
        return const GoToScreen(ScreenId.roleSelection);
      case ScreenId.signup:
        return const BackFromSignup();
      case ScreenId.otp:
        return const GoToScreen(ScreenId.login);
      case ScreenId.merchantOnboarding:
        // Reset role on back so the unauthenticated user cannot accidentally
        // reach authenticated screens via the merchant-back-to-storefront rule.
        return const GoToScreen(ScreenId.roleSelection, resetRole: true);
      case ScreenId.merchantSubcategorySelection:
        return const GoToScreen(ScreenId.merchantOnboarding);
      case ScreenId.merchantBenefits:
        return const BackFromMerchantBenefits();
      // Wizards / completion flows handle back with their own PopScope and
      // edge swipe; splash (and the null loading surface) is routing-driven.
      // Falling through to the tab rules below sent an authenticated user
      // with a role but no profile to the home screen.
      case ScreenId.merchantProfileForm:
      case ScreenId.clientOnboarding:
      case ScreenId.oauthCompletion:
      case ScreenId.splash:
      case null:
        return const StayOnScreen();
      // Role selection is the unauthenticated entry point.
      case ScreenId.roleSelection:
        return const StayOnScreen();
      case ScreenId.guestShell:
        return const GoToScreen(
          ScreenId.roleSelection,
          clearNested: true,
          resetRole: true,
        );
      // Guest / unauthenticated QR scanner was opened from role selection.
      case ScreenId.qrScanner when !s.isAuthenticated:
        return const GoToScreen(
          ScreenId.roleSelection,
          clearNested: true,
          resetRole: true,
        );
      default:
        break;
    }

    // 3) Merchant tab screens – back to the vitrine root unless already there.
    //    Only authenticated merchants may reach the storefront this way.
    if (s.isAuthenticated &&
        s.role == UserRole.merchant &&
        currentScreen != ScreenId.merchantStorefront) {
      return const GoToScreen(
        ScreenId.merchantStorefront,
        clearNested: true,
        activeTab: 'storefront',
      );
    }
    // 4) Client tab screens – back to home unless already there.
    if (s.isAuthenticated &&
        s.role == UserRole.client &&
        currentScreen != ScreenId.clientHome) {
      return const GoToScreen(
        ScreenId.clientHome,
        clearNested: true,
        activeTab: 'home',
      );
    }
    // 5) Already on root home – do nothing.
    return const StayOnScreen();
  }

  /// Base screen for a bottom-nav tab. Every tab target is a base screen
  /// (the nested stack is cleared).
  static ScreenId tabTarget(UserRole role, String tab) => switch (role) {
        UserRole.client => switch (tab) {
            'home' => ScreenId.clientHome,
            'discovery' => ScreenId.discovery,
            'notifications' => ScreenId.notifications,
            'loyalty' => ScreenId.loyalty,
            'profile' => ScreenId.clientProfile,
            _ => ScreenId.clientHome,
          },
        UserRole.merchant => switch (tab) {
            'communaute' => ScreenId.merchantClients,
            'rappels' => ScreenId.merchantRappels,
            'storefront' => ScreenId.merchantStorefront,
            'promotions' => ScreenId.merchantPromotions,
            'profile' => ScreenId.merchantProfile,
            _ => ScreenId.merchantStorefront,
          },
      };

  /// Legacy string navigation commands (`onNavigate('promotions')`) that
  /// open a nested screen. Commands with their own handling
  /// ('storefront', 'switch-to-…', 'storefront-edit-profile',
  /// 'store-preview', 'notifications-promos') return null here.
  static ScreenId? screenForCommand(
    String command, {
    required UserRole? role,
    required bool multiStoreEnabled,
  }) =>
      switch (command) {
        'discovery' => ScreenId.discovery,
        'qr-scanner' => ScreenId.qrScanner,
        'loyalty' => ScreenId.loyalty,
        'store-profile' => ScreenId.storeProfile,
        'notifications' => ScreenId.notifications,
        'messages' => role == UserRole.client
            ? ScreenId.messages
            : ScreenId.merchantMessages,
        'profile' => role == UserRole.client
            ? ScreenId.clientProfile
            : ScreenId.merchantProfile,
        'clients' => ScreenId.merchantClients,
        'promotions' => ScreenId.merchantPromotions,
        'qr-code' => ScreenId.merchantQr,
        'stats' => ScreenId.merchantStats,
        'reservations' => ScreenId.clientHome,
        'settings' => ScreenId.merchantProfile,
        'notifications-auto' => ScreenId.merchantNotificationsAuto,
        'e-fidelite' => ScreenId.merchantEFidelite,
        'account-preferences' => ScreenId.merchantAccountPreferences,
        'security' => ScreenId.merchantSecurity,
        'data-privacy' => ScreenId.merchantDataPrivacy,
        'pro-profile' => ScreenId.merchantProfileSummary,
        'merchant-identity-edit' => ScreenId.merchantIdentityEdit,
        'partners' => ScreenId.merchantPartners,
        'notifications-hub' => ScreenId.merchantNotificationsHub,
        'scheduled-notifications' => ScreenId.merchantScheduledNotifications,
        'gratification-config' => ScreenId.merchantGratificationConfig,
        'storefront-links' => ScreenId.merchantStorefrontLinks,
        'stores' when multiStoreEnabled => ScreenId.merchantStores,
        _ => null,
      };
}
