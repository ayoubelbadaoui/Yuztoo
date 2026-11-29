import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/infrastructure/firebase_providers.dart';
import '../domain/entities/force_update_config.dart';
import '../domain/force_update_decision.dart';
import '../domain/repositories/i_force_update_repository.dart';
import '../domain/repositories/installed_app_version_source.dart';
import 'force_update_config_state.dart';
import '../infrastructure/firestore_force_update_repository.dart';
import '../infrastructure/installed_app_version_reader.dart';

final forceUpdateRepositoryProvider = Provider<IForceUpdateRepository>((ref) {
  return FirestoreForceUpdateRepository(ref.watch(firebaseFirestoreProvider));
});

final installedAppVersionReaderProvider =
    Provider<InstalledAppVersionSource>((ref) {
  return const InstalledAppVersionReader();
});

/// Installed PackageInfo — refreshed on resume via [refreshForceUpdateProviders].
final installedAppVersionProvider =
    FutureProvider<InstalledAppVersion>((ref) async {
  return ref.watch(installedAppVersionReaderProvider).read();
});

/// Last config confirmed in this app session. Not invalidated on resume, so
/// a confirmed mandatory floor survives a refresh whose first read fails.
final forceUpdateSessionMemoryProvider =
    Provider<ForceUpdateSessionMemory>((ref) => ForceUpdateSessionMemory());

/// Live CRM config as explicit states: fresh value, or unavailable (with the
/// last confirmed value). Re-subscribes by itself after a failed read.
final forceUpdateConfigProvider =
    StreamProvider<ForceUpdateConfigState>((ref) {
  final repo = ref.watch(forceUpdateRepositoryProvider);
  return watchForceUpdateConfigState(
    subscribe: repo.watchConfig,
    memory: ref.watch(forceUpdateSessionMemoryProvider),
  );
});

/// Automatic decision: installed build vs CRM platform min.
///
/// - Nothing read yet → loading → the gate lets the app open.
/// - Read failing, nothing confirmed this session → not required
///   ([ForceUpdateConfigBasis.unavailable]): fail open.
/// - Read failing after a confirmed config → that config still applies
///   ([ForceUpdateConfigBasis.lastConfirmed]): a confirmed block stays.
/// - A fresh config, or an installed build at/above the floor, releases it.
/// - A failed re-read of the installed build keeps the last successful one;
///   with no successful read yet the gate fails open.
final forceUpdateDecisionProvider = Provider<AsyncValue<ForceUpdateDecision>>(
  (ref) {
    final configAsync = ref.watch(forceUpdateConfigProvider);
    final installedAsync = ref.watch(installedAppVersionProvider);

    return configAsync.when(
      loading: () => const AsyncValue.loading(),
      error: (e, st) => AsyncValue.error(e, st),
      data: (state) {
        final (config, basis) = switch (state) {
          ForceUpdateConfigFresh(:final config) =>
            (config, ForceUpdateConfigBasis.fresh),
          ForceUpdateConfigUnavailable(lastConfirmed: final last?) =>
            (last, ForceUpdateConfigBasis.lastConfirmed),
          ForceUpdateConfigUnavailable() =>
            (ForceUpdateConfig.disabled, ForceUpdateConfigBasis.unavailable),
        };
        // A failed re-read of the installed build (resume refresh) keeps the
        // last successful read: dropping it would turn a confirmed block into
        // "no decision", which the gate renders as the app. With no read yet
        // (first launch) a failure stays an error, so the gate fails open.
        final installed = installedAsync.valueOrNull;
        if (installed == null) {
          return installedAsync.hasError
              ? AsyncValue.error(
                  installedAsync.error!,
                  installedAsync.stackTrace ?? StackTrace.empty,
                )
              : const AsyncValue.loading();
        }
        return AsyncValue.data(
          evaluateForceUpdate(
            config: config,
            installed: installed,
            basis: basis,
          ),
        );
      },
    );
  },
);

/// Call on app resume so a CRM flip (or a store install) is picked up.
void refreshForceUpdateProviders(WidgetRef ref) {
  ref.invalidate(installedAppVersionProvider);
  // StreamProvider re-subscribes; keep the live CRM watch hot after resume.
  ref.invalidate(forceUpdateConfigProvider);
}
