import 'package:shared_preferences/shared_preferences.dart';

/// Persisted pending shop ("vitrine") link: a QR / NFC / App Link received
/// before the shell could open it survives a cold start that interrupts
/// onboarding (the user kills the app mid-signup).
///
/// Expires after [ttl] so a stale tap cannot hijack a later scan; a
/// timestamp in the future (device clock moved back) counts as expired.
/// Every operation is best-effort: the caller keeps an in-memory copy.
class PendingVitrineStore {
  PendingVitrineStore({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const String merchantIdKey = 'yuztoo.pending_vitrine_merchant_id';
  static const String recordedAtKey = 'yuztoo.pending_vitrine_recorded_at_ms';
  static const Duration ttl = Duration(hours: 24);

  final DateTime Function() _now;

  Future<void> save(String merchantId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(merchantIdKey, merchantId);
      await prefs.setInt(recordedAtKey, _now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(merchantIdKey);
      await prefs.remove(recordedAtKey);
    } catch (_) {}
  }

  /// The persisted merchant id while fresh; an expired entry is removed.
  Future<String?> readFresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(merchantIdKey);
      if (id == null || id.isEmpty) return null;
      final ts = prefs.getInt(recordedAtKey) ?? 0;
      final age = _now().difference(DateTime.fromMillisecondsSinceEpoch(ts));
      if (age.isNegative || age > ttl) {
        await prefs.remove(merchantIdKey);
        await prefs.remove(recordedAtKey);
        return null;
      }
      return id;
    } catch (_) {
      return null;
    }
  }
}
