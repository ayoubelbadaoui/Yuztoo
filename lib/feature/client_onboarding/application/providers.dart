// Client onboarding feature composition for presentation.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../infrastructure/shared_prefs_client_onboarding_draft_store.dart';
import 'client_onboarding_draft.dart';

export '../../auth/core/application/providers.dart'
    show
        authStateProvider,
        authControllerProvider,
        completeClientProfileProvider,
        updateAuthUserProfileProvider;

export '../../auth/core/application/state/auth_state.dart' show Authenticated;

/// Device storage for the client onboarding draft (overridable in tests).
final clientOnboardingDraftStoreProvider = Provider<ClientOnboardingDraftStore>(
  (ref) => const SharedPrefsClientOnboardingDraftStore(),
);
