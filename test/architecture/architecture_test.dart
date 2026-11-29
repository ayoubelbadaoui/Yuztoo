// W10 architecture checks over the resolved import / export / part graph.
//
// Hard rules fail on any violation. Ratcheted rules compare with the exact
// inherited baseline (test/architecture/inherited_edges.baseline): a new
// edge fails, and so does a baseline entry that no longer exists (remove
// resolved entries). Regenerate only after a deliberate change:
//   UPDATE_ARCHITECTURE_BASELINE=1 flutter test test/architecture/
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'import_graph.dart';

/// Composition points: may wire any feature (README "Initialized in
/// core/app_bootstrap.dart"; the app shell composes screens).
const wiringExceptions = <String, String>{
  'main.dart': 'app entry: ProviderScope, overrides, shell',
  'core/app_bootstrap.dart': 'Firebase / auth bootstrap wiring',
  'core/debug/debug_auto_login.dart': 'debug-only auto login wiring',
};

bool isComposition(String library) =>
    wiringExceptions.containsKey(library) || library.startsWith('app/');

const _sdkPackages = [
  'package:flutter/',
  'package:flutter_riverpod/',
  'package:riverpod/',
  'package:cloud_firestore/',
  'package:firebase_',
];

/// Every ratcheted violation as `rule source -> target`.
Set<String> ratchetedViolations(ImportGraph g) {
  final out = <String>{};
  for (final lib in g.libraries) {
    final src = Location.of(lib);
    for (final target in g.dependenciesOf(lib).keys) {
      final dst = g.locationOf(target);
      final edge = '$lib -> ${g.ownerOf(target)}';
      if (src.layer == 'application' && dst.layer == 'presentation') {
        out.add('application-to-presentation $edge');
      }
      if (src.layer == 'domain' &&
          const {'application', 'presentation', 'infrastructure'}
              .contains(dst.layer)) {
        out.add('domain-to-outer $edge');
      }
      if (src.layer == 'infrastructure' &&
          const {'application', 'presentation'}.contains(dst.layer)) {
        out.add('infrastructure-to-outer $edge');
      }
      if (src.area == 'feature' &&
          dst.area == 'feature' &&
          src.feature != dst.feature) {
        out.add('cross-feature $edge');
      }
    }
    if (src.layer == 'domain') {
      for (final ext in g.externalImportsOf(lib)) {
        if (_sdkPackages.any(ext.startsWith)) {
          out.add('domain-sdk $lib -> ${ext.split('/').first}');
        }
      }
    }
  }
  return out;
}

/// core → feature edges outside the declared wiring points.
List<String> coreToFeature(ImportGraph g) => [
      for (final lib in g.libraries)
        if (Location.of(lib).area == 'core' && !isComposition(lib))
          for (final e in g.dependenciesOf(lib).entries)
            if (g.locationOf(e.key).area == 'feature')
              '$lib -> ${e.key} (${e.value})',
    ];

const _baselinePath = 'test/architecture/inherited_edges.baseline';

void main() {
  final g = ImportGraph.load();

  group('graph resolution', () {
    test('every part resolves to an existing library that declares it', () {
      for (final MapEntry(key: part, value: owner) in g.partOwner.entries) {
        expect(g.files, contains(owner), reason: '$part → $owner');
        final declares = File('lib/$owner')
            .readAsStringSync()
            .contains("part '${part.split('/').last}'");
        expect(declares, isTrue, reason: '$owner must declare part $part');
      }
    });

    test('generated outputs are excluded as sources', () {
      expect(
          g.files.where((f) =>
              ImportGraph.isGenerated(f, File('lib/$f').readAsStringSync())),
          isEmpty);
      for (final generated in [
        'firebase_options.dart',
        'feature/merchant/domain/entities/merchant.freezed.dart',
        'l10n/app_localizations.dart',
      ]) {
        expect(File('lib/$generated').existsSync(), isTrue, reason: generated);
        expect(g.files, isNot(contains(generated)));
      }
    });

    group('W11 directive forms cannot bypass the checks', () {
      late Directory tmp;
      ImportGraph fixture(Map<String, String> files) {
        tmp = Directory.systemTemp.createTempSync('arch_fixture');
        for (final MapEntry(key: path, value: text) in files.entries) {
          File('${tmp.path}/$path')
            ..createSync(recursive: true)
            ..writeAsStringSync(text);
        }
        return ImportGraph.load(tmp.path);
      }

      tearDown(() => tmp.deleteSync(recursive: true));

      test('double-quoted, package and conditional URIs are all resolved', () {
        final f = fixture({
          'core/a.dart': 'import "package:flutter_yuztoo/feature/x/b.dart";\n'
              "import 'package:flutter/foundation.dart'\n"
              "    if (dart.library.io) '../feature/y/c.dart'\n"
              '    if (dart.library.html == "true") "../feature/z/d.dart";\n'
              "export '../feature/w/e.dart' show E;\n",
        });
        expect(
            f.dependenciesOf('core/a.dart').keys,
            containsAll([
              'feature/x/b.dart',
              'feature/y/c.dart',
              'feature/z/d.dart',
              'feature/w/e.dart',
            ]));
        expect(f.externalImportsOf('core/a.dart'),
            contains('package:flutter/foundation.dart'));
      });

      test('a hand-written *.g.dart is a source; a generated one is not', () {
        final f = fixture({
          'core/sneak.g.dart': "import '../feature/x/b.dart';\n",
          'core/real.g.dart':
              '// GENERATED CODE - DO NOT MODIFY BY HAND\npart of "x.dart";\n',
        });
        expect(f.files, contains('core/sneak.g.dart'));
        expect(f.files, isNot(contains('core/real.g.dart')));
      });

      test('parts take their owner (double-quoted part of)', () {
        final f = fixture({
          'core/lib.dart': "part 'lib_part.dart';\n",
          'core/lib_part.dart': 'part of "lib.dart";\n',
        });
        expect(f.ownerOf('core/lib_part.dart'), 'core/lib.dart');
      });
    });

    test('indirect edges follow export chains', () {
      // main.dart imports the auth providers library, which re-exports.
      final deps = g.dependenciesOf('main.dart');
      expect(deps.values.where((v) => v.contains(' via ')), isNotEmpty);
    });
  });

  group('hard rules', () {
    test('W10-A1 core depends on features only through declared wiring', () {
      expect(coreToFeature(g), isEmpty);
    });

    test('W10-A2 no application library exports presentation (UI barrels)', () {
      final barrels = [
        for (final lib in g.libraries)
          if (Location.of(lib).layer == 'application')
            for (final d in g.directives[lib]!)
              if (d.kind == 'export' &&
                  d.target != null &&
                  g.locationOf(d.target!).layer == 'presentation')
                '$lib exports ${d.target}',
      ];
      expect(barrels, isEmpty);
    });

    test('W10-A3 the concrete role cache is reachable only from auth wiring',
        () {
      const cache = 'feature/auth/core/infrastructure/role_cache_service.dart';
      const allowed = {
        'feature/auth/core/application/providers.dart', // wires the port
      };
      final users = [
        for (final lib in g.libraries)
          if (lib != cache &&
              !allowed.contains(lib) &&
              g.dependenciesOf(lib).containsKey(cache))
            '$lib (${g.dependenciesOf(lib)[cache]})',
      ];
      expect(users, isEmpty);
    });
  });

  test('ratcheted rules: exact inherited baseline', () {
    final current = ratchetedViolations(g).toList()..sort();
    final file = File(_baselinePath);
    if (Platform.environment['UPDATE_ARCHITECTURE_BASELINE'] == '1') {
      file.writeAsStringSync('${current.join('\n')}\n');
      return;
    }
    final baseline = file
        .readAsLinesSync()
        .where((l) => l.trim().isNotEmpty && !l.startsWith('#'))
        .toSet();
    final added = current.where((e) => !baseline.contains(e)).toList();
    final resolved = baseline.where((e) => !current.contains(e)).toList()
      ..sort();
    expect(added, isEmpty, reason: 'new architecture violations');
    expect(resolved, isEmpty,
        reason: 'resolved edges: remove them from $_baselinePath');
  });

  test('dependency matrix (report)', () {
    const cols = [...Location.layers, 'other'];
    final m = {
      for (final r in cols) r: {for (final c in cols) c: 0}
    };
    final pairs = <String>{};
    var crossDirectives = 0;
    for (final lib in g.libraries) {
      final src = Location.of(lib);
      for (final d in g.directives[lib]!) {
        final t = d.target;
        if (t == null) continue;
        final dst = g.locationOf(t);
        m[src.layer]![dst.layer] = m[src.layer]![dst.layer]! + 1;
        if (src.area == 'feature' &&
            dst.area == 'feature' &&
            src.feature != dst.feature) {
          crossDirectives++;
          pairs.add('${src.feature}->${dst.feature}');
        }
      }
    }
    final byRule = <String, int>{};
    for (final v in ratchetedViolations(g)) {
      final rule = v.split(' ').first;
      byRule[rule] = (byRule[rule] ?? 0) + 1;
    }
    final lines = [
      'libraries=${g.libraries.length} parts=${g.partOwner.length}',
      'source \\ target: ${cols.join(' ')}',
      for (final r in cols) '$r: ${cols.map((c) => m[r]![c]).join(' ')}',
      'cross-feature directives=$crossDirectives pairs=${pairs.length}',
      'core-to-feature (non-wiring)=${coreToFeature(g).length}',
      'ratcheted: ${(byRule.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}=${e.value}').join(' ')}',
    ];
    // ignore: avoid_print
    print(lines.join('\n'));
  });
}
