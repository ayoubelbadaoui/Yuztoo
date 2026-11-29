import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/auth_user.dart';
import '../domain/entities/user_profile_basics.dart';
import '../../../../core/domain/core/result.dart';
import '../../../../core/domain/entities/french_commune.dart';
import '../../../../core/infrastructure/firebase_providers.dart';
import 'auth_controller.dart';
import 'state/auth_state.dart';
import 'use_cases/sign_out.dart';
import 'use_cases/watch_auth_state.dart';
import 'use_cases/get_user_role.dart';
import 'use_cases/get_user_roles.dart';
import 'use_cases/get_user_city.dart';
import 'use_cases/get_user_profile_basics.dart';
import 'use_cases/update_user_city.dart';
import 'use_cases/get_connected_cities.dart';
import 'use_cases/get_connected_cities_metadata.dart';
import 'use_cases/set_connected_cities.dart';
import 'use_cases/is_merchant_onboarding_completed.dart';
import 'use_cases/patch_user_document.dart';
import 'use_cases/update_last_login_at.dart';
import 'use_cases/check_user_profile_complete.dart';
import 'use_cases/consume_force_merchant_next_login.dart';
import 'use_cases/mark_merchant_onboarding_completed.dart';
import 'use_cases/reload_current_user_profile.dart';
import 'use_cases/update_auth_user_profile.dart';
import 'use_cases/complete_client_profile.dart';
import 'use_cases/update_client_basic_info.dart';
import '../infrastructure/auth_repository_provider.dart';
import '../infrastructure/user_repository_provider.dart';
import '../infrastructure/role_cache_service.dart';
import '../domain/repositories/session_role_store.dart';

// Re-export infrastructure providers for use in application layer (for creating use cases)
export '../infrastructure/auth_repository_provider.dart' show authRepositoryProvider;
export '../infrastructure/role_cache_service.dart' show RoleCacheService;
export '../domain/repositories/session_role_store.dart' show SessionRoleStore;
export 'user_display_helpers.dart'
    show
        resolveDisplayName,
        resolveEmail,
        resolveCityForProfile,
        resolvePhone,
        avatarInitial;
// Note: roleCacheServiceProvider removed - not implemented yet

// Export navigation state provider
export 'navigation_state_provider.dart' show navigationStateProvider, NavigationState, NavigationLoading, NavigationUnauthenticated, NavigationAuthenticated, NavigationError;

export 'client_onboarding_routing.dart' show clientOnboardingCompletedFromFirestore;
export 'merchant_onboarding_routing.dart' show merchantOnboardingCompletedFromFirestore;
export 'oauth_post_signup_routing.dart'
    show
        oauthSignupIntendedRoleProvider,
        oauthSignupFreshProfileRoleProvider,
        clearOAuthSignupRoutingHints,
        clearOAuthSignupRoutingHintsFromWidget,
        resolveOAuthCompletionRole,
        resolveRoleAfterFreshOAuthSignup,
        waitForFirestoreProfileBasics;

final signOutProvider = Provider<SignOut>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return SignOut(repository);
});

final updateAuthUserProfileProvider = Provider<UpdateAuthUserProfile>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return UpdateAuthUserProfile(repository);
});

final markMerchantOnboardingCompletedProvider =
    Provider<MarkMerchantOnboardingCompleted>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return MarkMerchantOnboardingCompleted(repository);
});

final completeClientProfileProvider = Provider<CompleteClientProfile>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return CompleteClientProfile(repository);
});

final watchAuthStateProvider = Provider<WatchAuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return WatchAuthState(repository);
});

final reloadCurrentUserProfileProvider =
    Provider<ReloadCurrentUserProfile>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return ReloadCurrentUserProfile(repository);
});

/// Exposes raw auth stream results (useful for listeners).
final authResultStreamProvider = StreamProvider<Result<AuthUser?>>((ref) {
  return ref.watch(watchAuthStateProvider)();
});

/// Auth controller provider (moved from login feature to core for shared use)
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(
    signOut: ref.watch(signOutProvider),
    watchAuthState: ref.watch(watchAuthStateProvider),
    reloadCurrentUserProfile: ref.watch(reloadCurrentUserProfileProvider),
    // Wired with FCM cleanup in `main.dart` [ProviderScope.overrides].
    onClearDevicePushToken: null,
  );
});

/// Exposes auth state as a convenience for UI widgets.
final authStateProvider =
    Provider<AuthState>((ref) => ref.watch(authControllerProvider));

/// Current user ID when authenticated, null otherwise (for client features like followed merchants).
final currentUserIdProvider = Provider<String?>((ref) {
  final state = ref.watch(authControllerProvider);
  return state is Authenticated ? state.user.id : null;
});

/// Local cache for last selected role (fallback when Firestore role lookup fails).
final roleCacheServiceProvider = Provider<RoleCacheService>((ref) {
  return RoleCacheService();
});

/// Session-role port (last client / merchant shell per account). The app
/// shell depends on this, not on the concrete cache.
final sessionRoleStoreProvider = Provider<SessionRoleStore>(
  (ref) => ref.watch(roleCacheServiceProvider),
);

/// While true, [main.dart] defers routing when Firebase Auth is signed in but
/// `/users/{uid}` is missing — signup is collecting phone to create the profile.
final oauthFirestoreProfilePendingProvider = StateProvider<bool>((ref) => false);

/// Use case provider for getting user role
final getUserRoleProvider = Provider<GetUserRole>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return GetUserRole(repository);
});

/// Use case provider for getting user roles map
final getUserRolesProvider = Provider<GetUserRoles>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return GetUserRoles(repository);
});

/// Use case provider for getting user city
final getUserCityProvider = Provider<GetUserCity>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return GetUserCity(repository);
});

/// Use case provider for getting user email/phone/city (for merchant onboarding).
final getUserProfileBasicsProvider = Provider<GetUserProfileBasics>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return GetUserProfileBasics(repository);
});

/// Email / phone / city from Firestore (`/users/{uid}`) for client profile, fidélité, etc.
final userProfileBasicsProvider =
    FutureProvider.family<UserProfileBasics?, String>((ref, uid) async {
  final getBasics = ref.read(getUserProfileBasicsProvider);
  final result = await getBasics.call(uid);
  return result.fold((_) => null, (b) => b);
});

/// Use case provider for updating user city
final updateUserCityProvider = Provider<UpdateUserCity>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return UpdateUserCity(repository);
});

/// Use case provider for getting connected cities
final getConnectedCitiesProvider = Provider<GetConnectedCities>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return GetConnectedCities(repository);
});

/// Use case provider for setting connected cities
final setConnectedCitiesProvider = Provider<SetConnectedCities>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return SetConnectedCities(
    repository,
    catalog: ref.watch(cityCatalogRepositoryProvider),
  );
});

/// Connected cities for a user (from Firestore). Invalidate to refresh.
final connectedCitiesProvider =
    FutureProvider.family<List<String>, String>((ref, uid) async {
  final getCities = ref.read(getConnectedCitiesProvider);
  final result = await getCities.call(uid);
  return result.fold((_) => <String>[], (list) => list);
});

final getConnectedCitiesMetadataProvider =
    Provider<GetConnectedCitiesMetadata>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return GetConnectedCitiesMetadata(repository);
});

/// Official commune / EPCI metadata for [uid]'s connected cities.
final connectedCitiesMetadataProvider =
    FutureProvider.family<Map<String, FrenchCommune>, String>((ref, uid) async {
  final getMeta = ref.read(getConnectedCitiesMetadataProvider);
  final result = await getMeta.call(uid);
  return result.fold((_) => <String, FrenchCommune>{}, (map) => map);
});

/// Use case provider for checking merchant onboarding status
final isMerchantOnboardingCompletedProvider =
    Provider<IsMerchantOnboardingCompleted>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return IsMerchantOnboardingCompleted(repository);
});

/// Use case provider for patching user document (legacy migration)
final patchUserDocumentProvider = Provider<PatchUserDocument>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return PatchUserDocument(repository);
});

/// Use case provider for updating last login timestamp
final updateLastLoginAtProvider = Provider<UpdateLastLoginAt>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return UpdateLastLoginAt(repository);
});

/// Use case provider for consuming one-time merchant-first-login marker
final consumeForceMerchantNextLoginProvider =
    Provider<ConsumeForceMerchantNextLogin>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return ConsumeForceMerchantNextLogin(repository);
});

/// Use case provider for checking profile completeness
final checkUserProfileCompleteProvider = Provider<CheckUserProfileComplete>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return CheckUserProfileComplete(repository);
});

/// Use case provider for editing client profile basics (firstName, lastName, DOB).
final updateClientBasicInfoProvider = Provider<UpdateClientBasicInfo>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return UpdateClientBasicInfo(repository);
});

/// Calls [AuthRepository.linkWithGoogle] to link the currently signed-in
/// account with a Google credential (account association, not sign-in).
final linkWithGoogleProvider = Provider<Future<Result<AuthUser>> Function()>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.linkWithGoogle;
});

/// Calls [AuthRepository.linkWithApple] to link the currently signed-in
/// account with an Apple credential (association, not sign-in). iOS-only
/// in practice — UI consumers should gate the affordance on `Platform.isIOS`.
final linkWithAppleProvider = Provider<Future<Result<AuthUser>> Function()>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.linkWithApple;
});

/// Synchronously returns the list of provider IDs currently linked to the
/// signed-in Firebase user (e.g. 'google.com', 'apple.com', 'password').
final linkedProvidersProvider = Provider<List<String>>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.getLinkedProviders();
});
