import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/navigation/shell_chrome.dart';
import 'package:flutter_yuztoo/theme.dart';
import 'package:flutter_yuztoo/types.dart';

const _navy = Color(0xFF0E2A44);
const _header = Color(0xFF0B1F33);

void main() {
  ShellChrome of(ScreenId s, {bool nav = false, UserRole? role}) =>
      ShellChrome.of(s, showBottomNav: nav, role: role);

  test('auth screens: navy, light icons, own SafeArea', () {
    for (final s in [ScreenId.otp, ScreenId.roleSelection, ScreenId.signup]) {
      final c = of(s);
      expect(c.scaffoldBackground, _navy);
      expect(c.statusBarColor, _navy);
      expect(c.overlayStyle.statusBarIconBrightness, Brightness.light);
      expect(c.screenHandlesSafeArea, isTrue);
    }
    // Splash is dark too but gets the frame's SafeArea.
    expect(of(ScreenId.splash).screenHandlesSafeArea, isFalse);
  });

  test('storefront: cream background, dark status icons', () {
    final c = of(ScreenId.merchantStorefront, nav: true, role: UserRole.merchant);
    expect(c.scaffoldBackground, const Color(0xFFFDFBF7));
    expect(c.overlayStyle.statusBarIconBrightness, Brightness.dark);
    expect(c.overlayStyle.systemNavigationBarColor, _header);
  });

  test('client home: primary header, dark nav bar only with bottom nav', () {
    expect(of(ScreenId.clientHome).statusBarColor, YColors.primary);
    expect(
        of(ScreenId.clientHome, nav: true, role: UserRole.client)
            .overlayStyle
            .systemNavigationBarColor,
        _header);
    expect(of(ScreenId.clientHome).overlayStyle.systemNavigationBarColor,
        _navy);
  });

  test('notifications use the dark header colour behind the status bar', () {
    expect(of(ScreenId.notifications).statusBarColor, _header);
    expect(of(ScreenId.merchantGratificationConfig).statusBarColor, _header);
  });

  test('overlay style keeps the divider transparent and no contrast scrim', () {
    final s = of(ScreenId.discovery).overlayStyle;
    expect(s.systemNavigationBarDividerColor, const Color(0x00000000));
    expect(s.systemNavigationBarContrastEnforced, isFalse);
    expect(s, isA<SystemUiOverlayStyle>());
  });
}
