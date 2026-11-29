// Resolved import / export / part graph of lib/ (W10 architecture checks).
//
// - Directives are read from every hand-written Dart file under lib/.
//   Generated outputs (*.g.dart, *.freezed.dart, l10n, firebase_options)
//   are excluded as sources.
// - `package:flutter_yuztoo/...` and relative URIs resolve to lib paths;
//   other `package:` URIs are external (kept for the domain purity rule).
// - A part belongs to the library that declares it: it takes the owner's
//   area and layer, and the owner's directives cover it.
// - Indirect edges: importing a library that exports X depends on X too
//   (export chains are followed transitively).
import 'dart:io';

const _package = 'flutter_yuztoo';

/// Where a lib path lives.
class Location {
  const Location(this.area, this.feature, this.layer);

  /// `feature`, `core`, `app` (composition) or `root`.
  final String area;

  /// Top-level feature name (`auth/*` counts as `auth`), else null.
  final String? feature;

  /// presentation / application / domain / infrastructure / other.
  final String layer;

  static const layers = [
    'presentation',
    'application',
    'domain',
    'infrastructure',
  ];

  static Location of(String libPath) {
    final segs = libPath.split('/');
    final layer = segs.firstWhere(layers.contains, orElse: () => 'other');
    switch (segs.first) {
      case 'feature':
        return Location('feature', segs.length > 1 ? segs[1] : null, layer);
      case 'core':
        return Location('core', null, layer);
      case 'app':
        return Location('app', null, layer);
      default:
        return Location('root', null, layer);
    }
  }
}

/// One directive after resolution.
class Directive {
  const Directive(this.kind, this.target, {this.external});

  /// `import` or `export`.
  final String kind;

  /// lib-relative path, or null for an external package.
  final String? target;

  /// `package:name/...` for external packages.
  final String? external;
}

class ImportGraph {
  ImportGraph._(this.files, this.partOwner, this.directives);

  /// lib-relative paths of every hand-written Dart file.
  final List<String> files;

  /// part path → owning library path.
  final Map<String, String> partOwner;

  /// library path → its directives (parts have none of their own).
  final Map<String, List<Directive>> directives;

  static bool isGenerated(String p) =>
      p.endsWith('.g.dart') ||
      p.endsWith('.freezed.dart') ||
      p.startsWith('l10n/') ||
      p == 'firebase_options.dart';

  static final _directive = RegExp(
    r"""^\s*(import|export|part(?:\s+of)?)\s+'([^']+)'""",
    multiLine: true,
  );

  static ImportGraph load([String libDir = 'lib']) {
    final root = Directory(libDir);
    final files = <String>[];
    for (final e in root.listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      final rel = e.path.substring(root.path.length + 1).replaceAll(r'\', '/');
      if (!isGenerated(rel)) files.add(rel);
    }
    files.sort();
    final partOwner = <String, String>{};
    final directives = <String, List<Directive>>{};
    for (final f in files) {
      final text = File('$libDir/$f').readAsStringSync();
      final list = <Directive>[];
      for (final m in _directive.allMatches(text)) {
        final kind = m.group(1)!.replaceAll(RegExp(r'\s+'), ' ');
        final uri = m.group(2)!;
        if (kind == 'part of') {
          partOwner[f] = _resolve(f, uri)!;
          continue;
        }
        if (kind == 'part' || uri.startsWith('dart:')) continue;
        final target = _resolve(f, uri);
        list.add(target == null
            ? Directive(kind, null, external: uri)
            : Directive(kind, target));
      }
      directives[f] = list;
    }
    return ImportGraph._(files, partOwner, directives);
  }

  static String? _resolve(String from, String uri) {
    if (uri.startsWith('package:')) {
      const prefix = 'package:$_package/';
      return uri.startsWith(prefix) ? uri.substring(prefix.length) : null;
    }
    final dir =
        from.contains('/') ? from.substring(0, from.lastIndexOf('/')) : '';
    final parts = <String>[if (dir.isNotEmpty) ...dir.split('/')];
    for (final seg in uri.split('/')) {
      if (seg == '..') {
        if (parts.isNotEmpty) parts.removeLast();
      } else if (seg != '.') {
        parts.add(seg);
      }
    }
    return parts.join('/');
  }

  /// The library a file belongs to (itself, or the owner of a part).
  String ownerOf(String file) => partOwner[file] ?? file;

  Location locationOf(String file) => Location.of(ownerOf(file));

  /// Libraries (not parts).
  Iterable<String> get libraries =>
      files.where((f) => !partOwner.containsKey(f));

  final _exportClosure = <String, Set<String>>{};

  /// Everything [library] re-exports, transitively.
  Set<String> exportsOf(String library) {
    final cached = _exportClosure[library];
    if (cached != null) return cached;
    final out = <String>{};
    _exportClosure[library] = out; // cycle guard
    for (final d in directives[library] ?? const <Directive>[]) {
      final t = d.target;
      if (d.kind != 'export' || t == null) continue;
      if (out.add(t)) out.addAll(exportsOf(t));
    }
    return out;
  }

  /// Direct and indirect (through exports) internal dependencies of
  /// [library], with how each was reached.
  Map<String, String> dependenciesOf(String library) {
    final out = <String, String>{};
    for (final d in directives[library] ?? const <Directive>[]) {
      final t = d.target;
      if (t == null) continue;
      out.putIfAbsent(t, () => d.kind);
      for (final x in exportsOf(t)) {
        out.putIfAbsent(x, () => '${d.kind} via $t');
      }
    }
    return out;
  }

  /// External package URIs imported by [library].
  Iterable<String> externalImportsOf(String library) =>
      (directives[library] ?? const <Directive>[])
          .where((d) => d.external != null)
          .map((d) => d.external!);
}
