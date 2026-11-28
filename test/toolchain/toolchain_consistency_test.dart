// W01 — toolchain regression checks.
//
// These tests read the committed manifests and the CI workflow so that the
// SDK pin, the declared SDK floor, the resolved lockfile and the integration
// test setup cannot silently drift apart again (audit §3, "build verification
// and declared support disagree").
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Parses the leading `major.minor.patch` of a version string such as
/// `3.44.0`, `>=3.44.0` or `3.13.0-0`.
List<int> _parseVersion(String raw) {
  final match = RegExp(r'(\d+)\.(\d+)\.(\d+)').firstMatch(raw);
  if (match == null) {
    throw FormatException('No semantic version found in "$raw"');
  }
  return [for (var i = 1; i <= 3; i++) int.parse(match.group(i)!)];
}

int _compareVersions(List<int> a, List<int> b) {
  for (var i = 0; i < 3; i++) {
    final diff = a[i] - b[i];
    if (diff != 0) return diff;
  }
  return 0;
}

String _read(String path) => File(path).readAsStringSync();

/// `sdks: flutter: ">=X"` — the minimum Flutter required by the resolved graph.
String _lockFlutterFloor() {
  final match = RegExp(r'^sdks:\s*\n(?:\s+.*\n)*?\s+flutter:\s*"([^"]+)"',
          multiLine: true)
      .firstMatch(_read('pubspec.lock'));
  expect(match, isNotNull, reason: 'pubspec.lock has no sdks.flutter entry');
  return match!.group(1)!;
}

/// `environment: flutter: ">=X"` declared by the app itself.
String _pubspecFlutterConstraint() {
  final match = RegExp(
    r'^environment:\s*\n(?:\s+.*\n)*?\s+flutter:\s*"([^"]+)"',
    multiLine: true,
  ).firstMatch(_read('pubspec.yaml'));
  expect(match, isNotNull, reason: 'pubspec.yaml has no environment.flutter');
  return match!.group(1)!;
}

/// The `flutter-version:` pinned by the CI Flutter job.
String _ciFlutterPin() {
  final match = RegExp(r'^\s*flutter-version:\s*"?([0-9.]+)"?\s*$',
          multiLine: true)
      .firstMatch(_read('.github/workflows/qa.yml'));
  expect(match, isNotNull, reason: 'qa.yml pins no flutter-version');
  return match!.group(1)!;
}

/// Names of `dev_dependencies` entries declared as `sdk: flutter`.
/// Line-based so commented-out entries never count.
Set<String> _devDependencySdkPackages() {
  final lines = _read('pubspec.yaml').split('\n');
  final start = lines.indexWhere((l) => l.trimRight() == 'dev_dependencies:');
  if (start < 0) return const {};
  final result = <String>{};
  String? current;
  for (final line in lines.skip(start + 1)) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    if (!line.startsWith(' ')) break; // next top-level section
    final entry = RegExp(r'^  ([a-z0-9_]+):\s*$').firstMatch(line);
    if (entry != null) {
      current = entry.group(1);
      continue;
    }
    if (current != null && RegExp(r'^    sdk:\s*flutter\s*$').hasMatch(line)) {
      result.add(current);
    }
  }
  return result;
}

/// Uncommented YAML lines of the workflow, so commented-out steps never count.
List<String> _ciCommandLines() => _read('.github/workflows/qa.yml')
    .split('\n')
    .where((line) => !line.trimLeft().startsWith('#'))
    .toList();

void main() {
  group('W01 toolchain', () {
    test('W01-T1 CI Flutter pin satisfies the lockfile Flutter floor', () {
      final pin = _ciFlutterPin();
      final floor = _lockFlutterFloor();
      expect(
        _compareVersions(_parseVersion(pin), _parseVersion(floor)),
        greaterThanOrEqualTo(0),
        reason: 'CI installs Flutter $pin but pubspec.lock requires $floor, '
            'so CI cannot resolve the committed dependency graph.',
      );
    });

    test('W01-T2 pubspec Flutter floor is not below the lockfile floor', () {
      final declared = _pubspecFlutterConstraint();
      final floor = _lockFlutterFloor();
      expect(
        _compareVersions(_parseVersion(declared), _parseVersion(floor)),
        greaterThanOrEqualTo(0),
        reason: 'pubspec.yaml declares $declared but the locked packages '
            'require $floor; the declared support range is not buildable.',
      );
    });

    test('W01-T3 CI resolves dependencies with the committed lockfile', () {
      final pubGet = _ciCommandLines()
          .where((line) => line.contains('flutter pub get'))
          .toList();
      expect(pubGet, isNotEmpty, reason: 'qa.yml runs no flutter pub get');
      expect(
        pubGet.every((line) => line.contains('--enforce-lockfile')),
        isTrue,
        reason: 'CI must fail instead of re-resolving a different graph: '
            '$pubGet',
      );
    });

    test('W01-T4 CI runs the full Flutter test suite', () {
      final testLines = _ciCommandLines()
          .where((line) => RegExp(r'\bflutter test\b').hasMatch(line))
          .toList();
      expect(testLines, isNotEmpty, reason: 'qa.yml runs no flutter test');
      for (final line in testLines) {
        final args = line.split('flutter test').last.trim().split(RegExp(r'\s+'));
        final pathArgs = args.where((a) => a.isNotEmpty && !a.startsWith('-'));
        expect(
          pathArgs,
          isEmpty,
          reason: 'CI restricts the suite to $pathArgs instead of running '
              'every test under test/.',
        );
      }
    });

    test('W01-T5 integration entry points have their SDK package declared', () {
      final entryPoints = Directory('integration_test')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('_test.dart'))
          .toList();
      final usesDriver =
          File('test_driver/integration_test.dart').existsSync();
      if (entryPoints.isEmpty && !usesDriver) return;

      final declared = _devDependencySdkPackages().contains('integration_test');
      expect(
        declared,
        isTrue,
        reason: '${entryPoints.length} integration entry point(s) and the '
            'driver import package:integration_test, but pubspec.yaml does '
            'not declare it under dev_dependencies.',
      );
    });
  });
}
