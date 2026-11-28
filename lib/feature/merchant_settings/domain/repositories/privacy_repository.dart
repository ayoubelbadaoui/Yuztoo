/// Persistence for the RGPD privacy screen (consent + export request).
///
/// Methods throw on failure; the application layer turns that into an
/// explicit state instead of a silent default.
abstract interface class PrivacyRepository {
  /// `users/{uid}.analyticsConsent`; a missing field reads as `false`.
  Future<bool> readAnalyticsConsent(String uid);

  /// Merge-writes `analyticsConsent` on `users/{uid}`.
  Future<void> saveAnalyticsConsent(String uid, {required bool value});

  /// Creates / replaces the manual export request for [uid] (status pending).
  Future<void> requestDataExport({required String uid, String? email});
}

/// Writes the portable export to a shareable file and returns its path.
abstract interface class PortableExportFileWriter {
  Future<String> writeJson({required String fileName, required String json});
}
