#!/usr/bin/env bash
# W01 — fails if a dev_dependency Flutter plugin (integration_test) is
# packaged into an Android release build.
#
# Run after `flutter build apk --release --flavor <flavor>`.
# Usage: tool/check_release_plugins.sh [path/to/app-release.apk]
#
# Checks two independent signals:
#   1. The generated plugin registrant does not register any plugin marked
#      `dev_dependency: true` in .flutter-plugins-dependencies.
#   2. No dex file inside the release APK contains the plugin's Java package.
set -euo pipefail

cd "$(dirname "$0")/.."

APK="${1:-}"
if [[ -z "$APK" ]]; then
  APK="$(ls -t build/app/outputs/flutter-apk/app-*-release.apk 2>/dev/null | head -1 || true)"
fi
if [[ -z "$APK" || ! -f "$APK" ]]; then
  echo "FAIL: no release APK found (build one with flutter build apk --release --flavor dev)" >&2
  exit 2
fi

DEPS=".flutter-plugins-dependencies"
REGISTRANT="android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java"
[[ -f "$DEPS" ]] || { echo "FAIL: $DEPS missing (run flutter pub get)" >&2; exit 2; }
[[ -f "$REGISTRANT" ]] || { echo "FAIL: $REGISTRANT missing" >&2; exit 2; }

# Dev-only Android plugin names, e.g. "integration_test".
DEV_PLUGINS="$(python3 - "$DEPS" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
for plugin in data.get("plugins", {}).get("android", []):
    if plugin.get("dev_dependency"):
        print(plugin["name"])
PY
)"

if [[ -z "$DEV_PLUGINS" ]]; then
  echo "OK: no dev_dependency Android plugins declared"
  exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
# APK: classes*.dex at the root. AAB: base/dex/classes*.dex. -j flattens both.
unzip -q -o -j "$APK" 'classes*.dex' 'base/dex/classes*.dex' -d "$WORK" 2>/dev/null || true
if ! ls "$WORK"/classes*.dex >/dev/null 2>&1; then
  echo "FAIL: no dex files found in $APK" >&2
  exit 2
fi

# Control: the registrant class must be findable by name in the dex files,
# otherwise class names were obfuscated and the dex check proves nothing.
if ! grep -q -a "Lio/flutter/plugins/GeneratedPluginRegistrant;" "$WORK"/classes*.dex; then
  echo "FAIL: GeneratedPluginRegistrant not found by name in $APK; dex check is inconclusive" >&2
  exit 2
fi

status=0
for name in $DEV_PLUGINS; do
  # Registrant lines look like:
  #   ...add(new dev.flutter.plugins.integration_test.IntegrationTestPlugin());
  #   Log.e(TAG, "Error registering plugin integration_test, ...", e);
  if grep -qE "plugin ${name}, |\.${name}\." "$REGISTRANT"; then
    echo "FAIL: $REGISTRANT registers dev-only plugin '$name'" >&2
    status=1
  fi
  # Any class under a package path segment named after the plugin.
  if grep -q -a -E "L[a-z0-9_/]*/${name}/[A-Za-z0-9_\$]+;" "$WORK"/classes*.dex; then
    echo "FAIL: $APK contains classes from dev-only plugin '$name'" >&2
    status=1
  fi
done
if [[ $status -eq 0 ]]; then
  echo "OK: dev-only plugins ($(echo $DEV_PLUGINS | tr '\n' ' ')) absent from the registrant and from $APK"
fi
exit $status
