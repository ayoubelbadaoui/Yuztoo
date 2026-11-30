// Galaxy A17 (SM-A175F) as measured with adb: 1080×2340 px at 450 dpi, status
// bar 100 px, 3-button navigation bar 135 px. Used by the release-cleanup
// layout regressions: nothing tappable may end under the navigation bar.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/l10n/app_localizations.dart';

const galaxyDpr = 450 / 160;
const galaxyHeight = 2340 / galaxyDpr; // 832 logical px
const galaxyNavBarTop = (2340 - 135) / galaxyDpr; // 784 logical px

void useGalaxyA17(WidgetTester t) {
  t.view.devicePixelRatio = galaxyDpr;
  t.view.physicalSize = const Size(1080, 2340);
  t.view.padding = const FakeViewPadding(top: 100, bottom: 135);
  t.view.viewPadding = const FakeViewPadding(top: 100, bottom: 135);
  addTearDown(t.view.reset);
}

Widget frenchApp(Widget home) => MaterialApp(
      locale: const Locale('fr'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

/// [finder] is fully above the navigation bar and receives taps.
void expectAboveNavBar(WidgetTester t, Finder finder, {String? what}) {
  expect(finder, findsOneWidget, reason: '${what ?? finder} not found');
  final rect = t.getRect(finder);
  expect(rect.bottom, lessThanOrEqualTo(galaxyNavBarTop),
      reason: '${what ?? finder} ends under the navigation bar '
          '(bottom ${rect.bottom.toStringAsFixed(1)} > '
          '${galaxyNavBarTop.toStringAsFixed(1)})');
  expect(finder.hitTestable(), findsOneWidget,
      reason: '${what ?? finder} is not tappable');
}
