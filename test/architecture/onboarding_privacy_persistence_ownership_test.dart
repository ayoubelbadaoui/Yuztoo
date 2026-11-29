// W07 — preference / Firestore / file writes for the privacy screen and the
// onboarding drafts live in infrastructure, not in application or UI files.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Optional root (e.g. an exported older tree) to evaluate instead of '.'.
final _root = Platform.environment['ARCH_ROOT'] ?? '.';

const _sdkFree = <String>[
  'lib/feature/client_onboarding/application',
  'lib/feature/merchant_onboarding/application',
  'lib/feature/merchant_settings/presentation/data_privacy_screen.dart',
  'lib/feature/merchant_settings/application/analytics_consent_controller.dart',
];
const _prefsFree = <String>[
  'lib/feature/client_onboarding/presentation',
  'lib/feature/merchant_onboarding/presentation',
  'lib/feature/merchant/presentation/merchant_profile_form_screen.dart',
  'lib/feature/merchant/presentation/merchant_profile_form_screen.part.dart',
];

// Any import / export line, single or double quoted, including a
// conditional alternative on the same line (W11 hardening).
final _sdk = RegExp(r"""^(?:import|export)\b.*['"]"""
    r"""(package:(shared_preferences|cloud_firestore|path_provider)/|dart:io['"])""");
final _prefs =
    RegExp(r"""^(?:import|export)\b.*['"]package:shared_preferences/""");

Iterable<File> _files(String path) {
  final p = '$_root/$path';
  if (File(p).existsSync()) return [File(p)];
  if (!Directory(p).existsSync()) return const [];
  return Directory(p)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'));
}

List<String> _violations(List<String> paths, RegExp rule) => [
      for (final path in paths)
        for (final f in _files(path))
          for (final (i, line) in f.readAsLinesSync().indexed)
            if (rule.hasMatch(line.trim()))
              '${f.path.replaceFirst('$_root/', '')}:${i + 1} ${line.trim()}',
    ];

void main() {
  test(
      'W07-A1 drafts + privacy: no SDK / preference / file imports in '
      'application and privacy UI', () {
    final v = _violations(_sdkFree, _sdk);
    expect(v, isEmpty, reason: v.join('\n'));
  });

  test('W07-A2 onboarding screens do not touch SharedPreferences directly', () {
    final v = _violations(_prefsFree, _prefs);
    expect(v, isEmpty, reason: v.join('\n'));
  });
}
