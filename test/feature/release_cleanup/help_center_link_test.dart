// Release cleanup — « Centre d'aide » showed « Impossible d'ouvrir le centre
// d'aide » on the prod app (Android 17). On Android 11+ canLaunchUrl() answers
// false for https unless the manifest declares a <queries> VIEW intent, but
// launchUrl() itself works: the button must not gate on canLaunchUrl.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/profile/presentation/client_profile_screen.dart';
import 'package:flutter_yuztoo/l10n/app_localizations.dart';
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/link.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

/// Android 11+ without a <queries> entry: canLaunch says no, launch works.
class _Android11Launcher extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  final launched = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => false;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    return true;
  }
}

void main() {
  testWidgets('HELP-1 « Centre d\'aide » opens the help page', (t) async {
    final launcher = _Android11Launcher();
    final previous = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = previous);

    await t.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ClientProfileScreen(),
      ),
    ));
    await t.pumpAndSettle();

    await t.tap(find.text("Centre d'aide"));
    await t.pumpAndSettle();

    expect(launcher.launched, ['https://yuztoo.web.app/aide']);
    expect(find.text("Impossible d'ouvrir le centre d'aide"), findsNothing);
  });
}
