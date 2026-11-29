// W06 — domain layers touched by discovery / partner search must stay free of
// Firestore, concrete infrastructure, presentation and Flutter imports.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _domainDirs = [
  'lib/feature/discovery/domain',
  'lib/feature/merchant_partners/domain',
  'lib/feature/merchant_onboarding/domain',
];

final _forbidden = <String, RegExp>{
  'Firestore SDK': RegExp(r"^import 'package:cloud_firestore/"),
  'infrastructure': RegExp(r"^import '[^']*/infrastructure/"),
  'presentation': RegExp(r"^import '[^']*/presentation/"),
  'Flutter': RegExp(r"^import 'package:flutter/"),
};

void main() {
  test(
      'W06-A1 discovery/partner/onboarding domain imports are SDK- and UI-free',
      () {
    final violations = <String>[];
    for (final dir in _domainDirs) {
      final files = Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where(
              (f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'));
      for (final f in files) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          for (final rule in _forbidden.entries) {
            if (rule.value.hasMatch(lines[i].trim())) {
              violations
                  .add('${f.path}:${i + 1} (${rule.key}) ${lines[i].trim()}');
            }
          }
        }
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
