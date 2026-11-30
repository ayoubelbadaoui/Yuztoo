// Release cleanup — Paramètres Pro showed « Version 1.0.0 · Yuztoo » on the
// prod app 1.0.11: the label was hardcoded.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/presentation/app_version_label.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  testWidgets('VER-1 the version label shows the installed version',
      (t) async {
    PackageInfo.setMockInitialValues(
      appName: 'YuzToo',
      packageName: 'com.yuztoo.app',
      version: '1.0.12',
      buildNumber: '83',
      buildSignature: '',
    );
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(body: AppVersionLabel(style: TextStyle())),
    ));
    await t.pumpAndSettle();
    expect(find.text('Version 1.0.12 · Yuztoo'), findsOneWidget);
  });
}
