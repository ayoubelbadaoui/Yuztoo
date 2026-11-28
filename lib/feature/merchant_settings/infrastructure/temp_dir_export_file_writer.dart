import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/repositories/privacy_repository.dart';

/// Writes the export into the app temp directory (shared, then left to the OS).
class TempDirExportFileWriter implements PortableExportFileWriter {
  const TempDirExportFileWriter();

  @override
  Future<String> writeJson({
    required String fileName,
    required String json,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(json, flush: true);
    return file.path;
  }
}
