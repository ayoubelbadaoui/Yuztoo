import '../force_update_decision.dart';

/// Reads the installed app build. Injectable so the gate can be tested
/// without the platform (`package_info_plus`, `dart:io`).
abstract interface class InstalledAppVersionSource {
  Future<InstalledAppVersion> read();
}
