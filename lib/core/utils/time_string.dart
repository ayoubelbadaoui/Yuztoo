// Time-string normalisation shared by the opening-hours entity and the
// shared TimeSlotPicker. Pure Dart.

/// Converts any stored time string into the canonical `TimeSlotPicker` format:
/// `'Nh'` when minutes are zero, otherwise `'NhMM'` with two-digit minutes.
///
/// Handles the most common legacy and mis-typed formats:
///   '08:00' → '8h'     '08h00' → '8h'    '8H30' → '8h30'
///   '08:15' → '8h15'   '8h05'  → '8h05'  '8'    → '8h'
///   '8:58'  → '9h'     (minutes snapped to nearest 5-minute boundary)
///
/// Unknown formats (e.g. 'Fermé', '12:00 PM') are returned **unchanged** so
/// they remain visible rather than silently replaced with a wrong value.
String normalizeTimeString(String raw) {
  final s = raw.trim().toLowerCase();
  if (s.isEmpty) return raw;

  int? h;
  int? m;

  // Pattern 1: 'Nh' or 'NhMM' or 'Nhm' (h separator, optional minutes)
  final hPat = RegExp(r'^(\d{1,2})h(\d{0,2})$').firstMatch(s);
  if (hPat != null) {
    h = int.parse(hPat.group(1)!);
    final minStr = hPat.group(2)!;
    m = minStr.isEmpty ? 0 : int.parse(minStr);
  } else {
    // Pattern 2: 'N:MM' or 'NN:MM' (colon separator)
    final colon = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(s);
    if (colon != null) {
      h = int.parse(colon.group(1)!);
      m = int.parse(colon.group(2)!);
    } else {
      // Pattern 3: bare integer hour, e.g. '8' or '08'
      final bare = RegExp(r'^(\d{1,2})$').firstMatch(s);
      if (bare != null) {
        h = int.parse(bare.group(1)!);
        m = 0;
      }
    }
  }

  if (h == null || m == null) return raw; // unknown format → pass through

  // Snap minutes to the nearest 5-minute boundary (handles roll-over to next
  // hour for 58→60 etc.). The Cupertino wheel uses 5-minute intervals so any
  // value the user can pick is already aligned; this just sanitises legacy data.
  int snappedH = h;
  int snappedM = ((m + 2) ~/ 5) * 5;
  if (snappedM >= 60) {
    snappedM = 0;
    snappedH += 1;
  }

  // Clamp to the picker's supported range (6h – 23h55).
  if (snappedH < 6) return '6h';
  if (snappedH > 23) return '23h55';

  return snappedM == 0
      ? '${snappedH}h'
      : '${snappedH}h${snappedM.toString().padLeft(2, '0')}';
}
