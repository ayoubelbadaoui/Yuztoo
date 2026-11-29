import 'logger_service.dart';

/// Funnel / instrumentation events. Today forwarded to [LoggerService] as
/// `analytics.event` so they are grep-able in device logs and reach the
/// Crashlytics breadcrumb pipeline. When Firebase Analytics is added,
/// override [logEvent] (e.g. through a provider) and callers keep working.
class AnalyticsLog {
  const AnalyticsLog();

  void logEvent(String name, {Map<String, Object?>? parameters}) {
    LoggerService.logInfo(
      'analytics.event',
      context: <String, Object?>{
        'event': name,
        if (parameters != null) ...parameters,
      },
    );
  }
}
