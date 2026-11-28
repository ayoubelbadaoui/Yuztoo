import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/infrastructure/firebase_providers.dart';
import '../../merchant/application/providers.dart'
    show activeMerchantIdProvider;
import '../../merchant/infrastructure/merchant_repository_provider.dart';
import '../domain/repositories/privacy_repository.dart';
import '../infrastructure/firestore_privacy_repository.dart';
import '../infrastructure/temp_dir_export_file_writer.dart';
import 'portable_user_data_export.dart';
import 'use_cases/update_merchant_storefront_links.dart';
import 'use_cases/update_service_settings.dart';

export '../../auth/core/application/providers.dart' show authControllerProvider;
export '../../merchant/application/providers.dart'
    show
        activeMerchantIdProvider,
        currentMerchantForOwnerProvider,
        updateGratificationConfigProvider;

final updateServiceSettingsProvider = Provider<UpdateServiceSettings>((ref) {
  final repo = ref.watch(merchantRepositoryProvider);
  return UpdateServiceSettings(repo);
});

final updateMerchantStorefrontLinksProvider =
    Provider<UpdateMerchantStorefrontLinks>((ref) {
  final repo = ref.watch(merchantRepositoryProvider);
  return UpdateMerchantStorefrontLinks(repo);
});

/// RGPD Art. 20 — portable JSON built from Firestore reads permitted to the user.
final portableUserDataExportProvider = Provider<PortableUserDataExport>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  return PortableUserDataExport(firestore);
});

/// Active store id (for writes). Null while loading or when no store is linked.
/// Consent + export-request persistence for the privacy screen.
final privacyRepositoryProvider = Provider<PrivacyRepository>((ref) {
  return FirestorePrivacyRepository(ref.watch(firebaseFirestoreProvider));
});

/// Writes the portable export file (the screen then shares it).
final portableExportFileWriterProvider =
    Provider<PortableExportFileWriter>((ref) => const TempDirExportFileWriter());

final currentMerchantIdProvider = Provider<String?>(
  (ref) => ref.watch(activeMerchantIdProvider).valueOrNull,
);
