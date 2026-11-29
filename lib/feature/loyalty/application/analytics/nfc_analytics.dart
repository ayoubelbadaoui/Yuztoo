import '../../../../core/infrastructure/analytics_log.dart';

/// Funnel events emitted along the vitrine scan path (NFC tag read/write
/// events are owned by core NfcService: `NfcTagEvent`).
///
/// Names are kept stable and snake_case so they can be picked up
/// verbatim by Firebase Analytics, BigQuery exports or grep across
/// LoggerService output. **Do not rename without a migration plan.**
abstract class NfcAnalyticsEvent {
  static const String scanArrival = 'vitrine_scan_arrival';
  static const String scanResultGuest = 'vitrine_scan_result_guest';
  static const String scanResultNotFollowing =
      'vitrine_scan_result_not_following';
  static const String scanResultLoyaltyInactive =
      'vitrine_scan_result_loyalty_inactive';
  static const String scanResultVisitRecorded =
      'vitrine_scan_result_visit_recorded';
  static const String scanResultAwaitingMerchant =
      'vitrine_scan_result_awaiting_merchant';
  static const String scanResultCooldownBlocked =
      'vitrine_scan_result_cooldown_blocked';
  static const String scanResultError = 'vitrine_scan_result_error';
}

/// Scan-funnel analytics: the shared [AnalyticsLog] sink (tests subclass it
/// to record events).
class NfcAnalytics extends AnalyticsLog {
  const NfcAnalytics();
}
