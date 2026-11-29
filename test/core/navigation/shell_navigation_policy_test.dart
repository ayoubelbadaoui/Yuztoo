import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/navigation/shell_navigation_policy.dart';
import 'package:flutter_yuztoo/types.dart';

ShellNavState _s(
  ScreenId? screen, {
  List<ScreenId> nested = const [],
  UserRole? role,
  bool auth = false,
}) =>
    ShellNavState(
      authScreen: screen,
      nestedStack: nested,
      role: role,
      isAuthenticated: auth,
    );

ShellBackDecision _back(ScreenId? screen,
        {List<ScreenId> nested = const [],
        UserRole? role,
        bool auth = false}) =>
    ShellNavigationPolicy.systemBack(
        _s(screen, nested: nested, role: role, auth: auth));

void main() {
  group('systemBack', () {
    test('nested sub-screen pops one level', () {
      expect(
          _back(ScreenId.clientHome,
              nested: [ScreenId.loyalty], role: UserRole.client, auth: true),
          isA<PopNestedScreen>());
    });

    test('auth flow steps back through the auth screens', () {
      expect(_back(ScreenId.login), const GoToScreen(ScreenId.roleSelection));
      expect(_back(ScreenId.signup), isA<BackFromSignup>());
      expect(_back(ScreenId.otp), const GoToScreen(ScreenId.login));
      expect(_back(ScreenId.merchantOnboarding),
          const GoToScreen(ScreenId.roleSelection, resetRole: true));
      expect(_back(ScreenId.merchantSubcategorySelection),
          const GoToScreen(ScreenId.merchantOnboarding));
      expect(_back(ScreenId.merchantBenefits), isA<BackFromMerchantBenefits>());
    });

    test('guest exits drop the role and the stack', () {
      const exit = GoToScreen(ScreenId.roleSelection,
          clearNested: true, resetRole: true);
      expect(_back(ScreenId.guestShell), exit);
      expect(_back(ScreenId.qrScanner, role: UserRole.client), exit);
    });

    test('W09-B1/B5: completion, splash and loading never jump home', () {
      for (final role in UserRole.values) {
        for (final screen in [
          ScreenId.oauthCompletion,
          ScreenId.splash,
          null,
          ScreenId.clientOnboarding,
          ScreenId.merchantProfileForm,
          ScreenId.roleSelection,
        ]) {
          expect(_back(screen, role: role, auth: true), isA<StayOnScreen>(),
              reason: '$screen $role');
        }
      }
    });

    test('tab screens go back to the role root, roots stay', () {
      expect(
          _back(ScreenId.loyalty, role: UserRole.client, auth: true),
          const GoToScreen(ScreenId.clientHome,
              clearNested: true, activeTab: 'home'));
      expect(
          _back(ScreenId.qrScanner, role: UserRole.client, auth: true),
          const GoToScreen(ScreenId.clientHome,
              clearNested: true, activeTab: 'home'));
      expect(
          _back(ScreenId.merchantPromotions,
              role: UserRole.merchant, auth: true),
          const GoToScreen(ScreenId.merchantStorefront,
              clearNested: true, activeTab: 'storefront'));
      expect(_back(ScreenId.clientHome, role: UserRole.client, auth: true),
          isA<StayOnScreen>());
      expect(
          _back(ScreenId.merchantStorefront,
              role: UserRole.merchant, auth: true),
          isA<StayOnScreen>());
      // Signed out: never reaches a tab root.
      expect(
          _back(ScreenId.loyalty, role: UserRole.client), isA<StayOnScreen>());
    });
  });

  test('edge swipe is defined for every screen and matches back', () {
    expect(ShellNavigationPolicy.canEdgeSwipeBack(_s(null)), isFalse);
    expect(
        ShellNavigationPolicy.canEdgeSwipeBack(
            _s(ScreenId.clientHome, nested: [ScreenId.storeProfile])),
        isTrue);
    for (final s in [
      ScreenId.splash,
      ScreenId.oauthCompletion,
      ScreenId.clientOnboarding,
      ScreenId.clientHome,
    ]) {
      expect(ShellNavigationPolicy.canEdgeSwipeBack(_s(s)), isFalse,
          reason: '$s');
    }
    expect(ShellNavigationPolicy.canEdgeSwipeBack(_s(ScreenId.signup)), isTrue);
    expect(
        ShellNavigationPolicy.canEdgeSwipeBack(_s(ScreenId.loyalty)), isTrue);
  });

  test('bottom nav: role tabs only; merchant discovery hides it', () {
    expect(
        ShellNavigationPolicy.showBottomNav(
            _s(ScreenId.clientHome, role: UserRole.client)),
        isTrue);
    expect(
        ShellNavigationPolicy.showBottomNav(_s(ScreenId.clientHome)), isFalse);
    expect(
        ShellNavigationPolicy.showBottomNav(
            _s(ScreenId.discovery, role: UserRole.merchant)),
        isFalse);
    expect(
        ShellNavigationPolicy.showBottomNav(_s(ScreenId.clientHome,
            nested: [ScreenId.storeProfile], role: UserRole.client)),
        isFalse);
  });

  test('tab targets and unknown-tab fallbacks', () {
    expect(ShellNavigationPolicy.tabTarget(UserRole.client, 'loyalty'),
        ScreenId.loyalty);
    expect(ShellNavigationPolicy.tabTarget(UserRole.client, '?'),
        ScreenId.clientHome);
    expect(ShellNavigationPolicy.tabTarget(UserRole.merchant, 'communaute'),
        ScreenId.merchantClients);
    expect(ShellNavigationPolicy.tabTarget(UserRole.merchant, '?'),
        ScreenId.merchantStorefront);
  });

  test('legacy commands: role-dependent targets, multi-store gate', () {
    ScreenId? cmd(String c, UserRole? r, {bool multi = false}) =>
        ShellNavigationPolicy.screenForCommand(c,
            role: r, multiStoreEnabled: multi);
    expect(cmd('messages', UserRole.client), ScreenId.messages);
    expect(cmd('messages', UserRole.merchant), ScreenId.merchantMessages);
    expect(cmd('profile', null), ScreenId.merchantProfile);
    expect(cmd('stores', UserRole.merchant), isNull);
    expect(
        cmd('stores', UserRole.merchant, multi: true), ScreenId.merchantStores);
    expect(cmd('storefront', UserRole.merchant), isNull,
        reason: 'handled by the shell itself');
  });
}
