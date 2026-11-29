// Where a signed-in account goes: role + onboarding lookups with retries,
// fallbacks and the sign-out recovery, as one typed answer.
//
// The shell owns the screen state and applies the answer; this owns the
// lookup / retry decisions. Every await is followed by [isCurrent]: a
// resolution belongs to the uid and routing run that started it, and stops
// with no side effect once a newer run or another account took over.
import 'dart:async';

import '../../core/domain/core/result.dart';
import '../../feature/auth/core/application/oauth_post_signup_routing.dart';
import '../../feature/auth/core/domain/entities/auth_user.dart';
import '../../feature/auth/core/domain/entities/user_profile_basics.dart';
import '../../feature/auth/core/domain/repositories/session_role_store.dart';
import '../../types.dart';

/// The answer for one signed-in account.
sealed class SessionRoute {
  const SessionRoute();
}

/// Show [screen] as the account's base screen.
final class SessionDestination extends SessionRoute {
  const SessionDestination({
    required this.screen,
    required this.role,
    required this.dualProfile,
  });

  final ScreenId screen;
  final UserRole role;

  /// Client + merchant on the same account (role switch offered).
  final bool dualProfile;
}

/// The profile is still being written (OAuth phone collection / OTP):
/// finish it on the completion screen, never sign out.
final class SessionNeedsProfileCompletion extends SessionRoute {
  const SessionNeedsProfileCompletion();
}

/// No usable profile: push token cleared, then signed out. Show role
/// selection.
final class SessionDenied extends SessionRoute {
  const SessionDenied();
}

/// A newer routing run or another account owns the session now; nothing
/// was changed.
final class SessionSuperseded extends SessionRoute {
  const SessionSuperseded();
}

/// Signup-flow hints and UI fallbacks read while resolving.
class SessionRoutingHints {
  const SessionRoutingHints({
    required this.freshOAuthRole,
    required this.profilePending,
    required this.shellRole,
    required this.intendedOAuthRole,
    required this.clearProfilePending,
    required this.clearRoutingHints,
  });

  /// Role of a profile just written by Google / Apple signup (trusted
  /// while Firestore catches up). Read once at the start.
  final UserRole? freshOAuthRole;

  /// OAuth phone collection / OTP signup still writing users/{uid}.
  final bool Function() profilePending;

  /// Role chosen in the UI (role selection, login).
  final UserRole? Function() shellRole;
  final UserRole? Function() intendedOAuthRole;
  final void Function() clearProfilePending;
  final void Function() clearRoutingHints;
}

class SessionRouteResolver {
  SessionRouteResolver({
    required this.readRole,
    required this.readProfileBasics,
    required this.readRoles,
    required this.hasLinkedMerchantAccount,
    required this.clientOnboardingCompleted,
    required this.merchantOnboardingCompleted,
    required this.roleStore,
    required this.clearPushToken,
    required this.signOut,
  });

  final Future<Result<UserRole?>> Function(String uid) readRole;
  final Future<Result<UserProfileBasics?>> Function(String uid)
      readProfileBasics;
  final Future<Result<Map<String, bool>?>> Function(String uid) readRoles;
  final Future<bool> Function() hasLinkedMerchantAccount;
  final Future<bool> Function(String uid) clientOnboardingCompleted;
  final Future<bool> Function(String uid) merchantOnboardingCompleted;
  final SessionRoleStore roleStore;
  final Future<void> Function(String uid) clearPushToken;
  final Future<void> Function() signOut;

  static const roleReadTimeout = Duration(seconds: 6);
  static const extraWaitStep = Duration(milliseconds: 500);
  static const extraWaitReadTimeout = Duration(seconds: 5);

  Future<SessionRoute> resolve(
    AuthUser user, {
    required bool Function() isCurrent,
    required SessionRoutingHints hints,
  }) async {
    final uid = user.id;
    try {
      final freshOAuthRole = hints.freshOAuthRole;
      final roleAttempts = freshOAuthRole != null ? 10 : 3;
      UserRole? role;

      // A read that timed out / threw tells us nothing about whether the
      // profile exists. Track it so a slow network never signs the user out.
      var networkInconclusive = false;

      // Retry to absorb eventual consistency right after signup/profile writes.
      for (var attempt = 0; attempt < roleAttempts; attempt++) {
        if (attempt > 0) {
          await Future<void>.delayed(Duration(milliseconds: 150 * attempt));
        }
        try {
          final result = await readRole(uid).timeout(roleReadTimeout);
          role = result.fold((_) => null, (r) => r);
        } catch (_) {
          networkInconclusive = true;
          role = null;
        }
        if (role != null) break;
      }
      if (!isCurrent()) return const SessionSuperseded();

      // No `/users/{uid}` (e.g. brand-new Google/Apple account). Never trust
      // the role cache alone — that produced a ghost session.
      if (role == null) {
        var hasFirestoreProfile = false;
        final basicsAttempts = freshOAuthRole != null ? 10 : 3;
        for (var attempt = 0; attempt < basicsAttempts; attempt++) {
          if (attempt > 0) {
            await Future<void>.delayed(Duration(milliseconds: 150 * attempt));
          }
          try {
            final basics =
                await readProfileBasics(uid).timeout(roleReadTimeout);
            hasFirestoreProfile = basics.fold((_) => false, (b) => b != null);
          } catch (_) {
            networkInconclusive = true;
          }
          if (hasFirestoreProfile) break;
        }
        if (!isCurrent()) return const SessionSuperseded();

        if (!hasFirestoreProfile && hints.profilePending()) {
          return const SessionNeedsProfileCompletion();
        }

        // Only sign out on a definitive "no profile". When reads merely
        // timed out, fall through to the cached-role fallback below.
        if (!hasFirestoreProfile && !networkInconclusive) {
          if (freshOAuthRole != null) {
            // Profile was just written — trust the intended role rather
            // than signing out while Firestore catches up.
            role = freshOAuthRole;
          } else {
            hints.clearProfilePending();
            hints.clearRoutingHints();
            return await _deny(uid, isCurrent);
          }
        }
      }

      // Firestore role unreadable (e.g. rules lag): fall back to the cached
      // role so signup/login can proceed without bouncing to auth screens.
      if (role == null) {
        try {
          role = await roleStore.readLastSelectedRole(userId: uid);
        } catch (_) {}
        role ??= hints.shellRole();
        role ??= hints.intendedOAuthRole();
        role ??= freshOAuthRole;
      }
      if (!isCurrent()) return const SessionSuperseded();

      if (role == null && freshOAuthRole != null) {
        role = await resolveRoleAfterFreshOAuthSignup(
          fetchRole: () => readRole(uid),
          intendedRole: freshOAuthRole,
        );
        if (!isCurrent()) return const SessionSuperseded();
      }

      // No fallback role (first open after a fresh install): wait only
      // briefly for users/{uid} to appear. Long waits keep users stuck on
      // splash when Firestore rules deny reads.
      if (role == null) {
        final maxExtraWaitMs = freshOAuthRole != null ? 8000 : 3000;
        var elapsed = 0;
        while (role == null && elapsed < maxExtraWaitMs) {
          await Future<void>.delayed(extraWaitStep);
          if (!isCurrent()) return const SessionSuperseded();
          elapsed += extraWaitStep.inMilliseconds;
          try {
            final result = await readRole(uid).timeout(extraWaitReadTimeout);
            role = result.fold((_) => null, (r) => r);
          } catch (_) {
            // Slow network: keep waiting until maxExtraWaitMs.
          }
        }
        role ??= freshOAuthRole;
      }
      if (!isCurrent()) return const SessionSuperseded();

      // Still no role after every fallback: deny the session.
      if (role == null) {
        hints.clearRoutingHints();
        return await _deny(uid, isCurrent);
      }

      role = await _roleForSession(uid, role);
      if (!isCurrent()) return const SessionSuperseded();

      // Target screen strictly from Firestore role + onboarding.
      final ScreenId screen;
      if (role == UserRole.client) {
        screen = await clientOnboardingCompleted(uid)
            ? ScreenId.clientHome
            : ScreenId.clientOnboarding;
      } else {
        // Merchant gate: no dashboard access until onboarding is completed.
        screen = await merchantOnboardingCompleted(uid)
            ? ScreenId.merchantStorefront
            : ScreenId.merchantProfileForm;
      }
      if (!isCurrent()) return const SessionSuperseded();

      final roles = user.roles;
      var dualProfile =
          roles != null && roles['client'] == true && roles['merchant'] == true;
      if (!dualProfile && role == UserRole.client) {
        dualProfile = await hasLinkedMerchantAccount();
        if (!isCurrent()) return const SessionSuperseded();
      }
      return SessionDestination(
        screen: screen,
        role: role,
        dualProfile: dualProfile,
      );
    } catch (_) {
      // Fail closed: keep access guarded when routing cannot be resolved.
      if (!isCurrent()) return const SessionSuperseded();
      try {
        try {
          await clearPushToken(uid);
        } catch (_) {}
        await signOut();
      } catch (_) {}
      return const SessionDenied();
    }
  }

  /// Push token is cleared BEFORE sign-out (the token write needs the
  /// session); sign-out only while this resolution still owns it.
  Future<SessionRoute> _deny(String uid, bool Function() isCurrent) async {
    try {
      await clearPushToken(uid);
    } catch (_) {}
    if (!isCurrent()) return const SessionSuperseded();
    await signOut();
    return const SessionDenied();
  }

  /// Dual-capable accounts (client + merchant) restore the last shell
  /// chosen on this device; others keep [firestoreRole].
  Future<UserRole> _roleForSession(String uid, UserRole firestoreRole) async {
    final rolesResult = await readRoles(uid);
    final rolesMap = rolesResult.fold((_) => null, (m) => m);

    final canClient =
        rolesMap?['client'] == true || firestoreRole == UserRole.client;
    var canMerchant =
        rolesMap?['merchant'] == true || firestoreRole == UserRole.merchant;
    if (!canMerchant) {
      try {
        canMerchant = await hasLinkedMerchantAccount();
      } catch (_) {
        canMerchant = false;
      }
    }
    if (!canClient || !canMerchant) return firestoreRole;

    try {
      final last = await roleStore.readLastSelectedRole(userId: uid);
      if (last == UserRole.client && canClient) return UserRole.client;
      if (last == UserRole.merchant && canMerchant) return UserRole.merchant;
    } catch (_) {}
    return firestoreRole;
  }
}
