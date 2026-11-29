// W10 — OAuthSignupController._start: each outcome's effects, in order.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/auth_controller.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/auth_error_mapper.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/use_cases/patch_user_document.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/use_cases/sign_out.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/use_cases/update_last_login_at.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/auth_failure.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/finalize_oauth_signup.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/oauth_signup_controller.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/oauth_signup_outcome.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/start_oauth_signup.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/state/oauth_signup_state.dart';
import 'package:flutter_yuztoo/types.dart';

const _user = AuthUser(id: 'u1', email: 'u1@x.fr');

class _Start implements StartOAuthSignup {
  _Start(this.outcome, this.log);
  final OAuthSignupOutcome outcome;
  final List<String> log;
  @override
  Future<OAuthSignupOutcome> google() async {
    log.add('provider:google');
    return outcome;
  }

  @override
  Future<OAuthSignupOutcome> apple() async {
    log.add('provider:apple');
    return outcome;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Finalize implements FinalizeOAuthSignup {
  _Finalize(this.log);
  final List<String> log;
  Result<Unit> result = const Right(unit);
  @override
  Future<Result<Unit>> call({
    required AuthUser authUser,
    required UserRole role,
    required String phoneNumber,
    String? firstNameOverride,
    String? lastNameOverride,
  }) async {
    log.add('finalize:${role.name}:"$phoneNumber"');
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Patch implements PatchUserDocument {
  _Patch(this.log);
  final List<String> log;
  @override
  Future<Result<Unit>> call(String uid) async {
    log.add('patch');
    return const Right(unit);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _LastLogin implements UpdateLastLoginAt {
  _LastLogin(this.log);
  final List<String> log;
  @override
  Future<Result<Unit>> call(String uid,
      {String? displayName, String? photoUrl}) async {
    log.add('lastLogin');
    return const Right(unit);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _SignOut implements SignOut {
  _SignOut(this.log);
  final List<String> log;
  @override
  Future<Result<Unit>> call() async {
    log.add('signOut');
    return const Right(unit);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Auth implements AuthController {
  _Auth(this.log);
  final List<String> log;
  @override
  Future<void> refreshAuthState() async => log.add('refresh');
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

({OAuthSignupController c, List<String> log}) _make(
  OAuthSignupOutcome outcome, {
  Result<Unit> finalize = const Right(unit),
}) {
  final log = <String>[];
  final c = OAuthSignupController(
    startOAuthSignup: _Start(outcome, log),
    finalizeOAuthSignup: _Finalize(log)..result = finalize,
    signOut: _SignOut(log),
    updateLastLoginAt: _LastLogin(log),
    patchUserDocument: _Patch(log),
    authController: _Auth(log),
    setOAuthFirestorePending: (p) => log.add('pending:$p'),
    setFreshProfileRole: (r) => log.add('freshRole:${r.name}'),
    clearRoutingHints: () => log.add('hints'),
    getOAuthCompletionRole: () => UserRole.client,
  );
  c.addListener((s) => log.add('state:${s.runtimeType}'),
      fireImmediately: false);
  return (c: c, log: log);
}

void main() {
  test(
      'W10-O1 cancellation (sheet dismissed): pending cleared, hints cleared, '
      'back to idle, no error, no refresh', () async {
    final (:c, :log) = _make(const OAuthSignupOutcomeFailure(
        failure: UserCancelledFailure(), cancelled: true));
    await c.startApple();
    expect(log, [
      'pending:true',
      'state:OAuthSignupAuthenticating',
      'provider:apple',
      'pending:false',
      'hints',
      'state:OAuthSignupIdle',
    ]);
  });

  test('W10-O2 credential failure: same clean-up, then a mapped error',
      () async {
    const failure = AccountDisabledFailure();
    final (:c, :log) = _make(const OAuthSignupOutcomeFailure(failure: failure));
    await c.startGoogle();
    expect(log, [
      'pending:true',
      'state:OAuthSignupAuthenticating',
      'provider:google',
      'pending:false',
      'hints',
      'state:OAuthSignupError',
    ]);
    expect((c.debugState as OAuthSignupError).message,
        AuthErrorMapper.displayMessage(failure));
    expect((c.debugState as OAuthSignupError).authUser, isNull);
  });

  test(
      'W10-O3 existing user: pending cleared BEFORE the auth refresh; '
      'routing hints kept for the shell', () async {
    final (:c, :log) = _make(const OAuthSignupOutcomeExistingUser());
    await c.startGoogle();
    await pumpEventQueue();
    expect(log, [
      'pending:true',
      'state:OAuthSignupAuthenticating',
      'provider:google',
      'pending:false',
      'state:OAuthSignupExistingUser',
      'refresh',
    ]);
  });

  test(
      'W10-O4 new Google user: completion form, pending kept (profile not '
      'written yet)', () async {
    final (:c, :log) = _make(const OAuthSignupOutcomeNeedsCompletion(
        authUser: _user,
        needsName: true,
        provider: OAuthSignupProvider.google));
    await c.startGoogle();
    expect(log, [
      'pending:true',
      'state:OAuthSignupAuthenticating',
      'provider:google',
      'state:OAuthSignupNeedsCompletion',
    ]);
    expect((c.debugState as OAuthSignupNeedsCompletion).needsName, isTrue);
  });

  test(
      'W10-O5 new Apple user: finalized at once (no prompt), then fresh role, '
      'pending cleared, completed, refresh', () async {
    final (:c, :log) = _make(const OAuthSignupOutcomeNeedsCompletion(
        authUser: _user, needsName: true, provider: OAuthSignupProvider.apple));
    await c.startApple();
    await pumpEventQueue();
    expect(log, [
      'pending:true',
      'state:OAuthSignupAuthenticating',
      'provider:apple',
      'state:OAuthSignupSubmitting',
      'finalize:client:""',
      'patch',
      'lastLogin',
      'freshRole:client',
      'pending:false',
      'state:OAuthSignupCompleted',
      'refresh',
    ]);
  });

  test('W10-O6 a second tap while authenticating is ignored', () async {
    final (:c, :log) = _make(const OAuthSignupOutcomeExistingUser());
    final first = c.startGoogle();
    await c.startApple();
    await first;
    expect(log.where((e) => e.startsWith('provider:')), ['provider:google']);
  });

  test(
      'W10-O7 profile write failure keeps the session and the form data; '
      'Apple never asks for the name; dismiss returns to the form', () async {
    const failure = NetworkFailure();
    for (final (provider, expectNeedsName) in [
      (OAuthSignupProvider.google, true),
      (OAuthSignupProvider.apple, false),
    ]) {
      final (:c, :log) = _make(
        OAuthSignupOutcomeNeedsCompletion(
            authUser: _user, needsName: true, provider: provider),
        finalize: const Left(failure),
      );
      if (provider == OAuthSignupProvider.apple) {
        await c.startApple();
      } else {
        await c.startGoogle();
        await c.submitCompletion(role: UserRole.client, phoneE164: '+33600');
      }
      final err = c.debugState as OAuthSignupError;
      expect(err.message, AuthErrorMapper.displayMessage(failure));
      expect((err.authUser, err.needsName, err.provider),
          (_user, expectNeedsName, provider));
      expect(log, isNot(contains('signOut')));
      expect(log, isNot(contains('pending:false')),
          reason: 'profile still not written');
      c.dismissError();
      final back = c.debugState as OAuthSignupNeedsCompletion;
      expect((back.authUser, back.needsName, back.provider),
          (_user, expectNeedsName, provider));
    }
  });

  test('W10-O8 dismissing an error without an OAuth user goes back to idle',
      () async {
    final (:c, log: _) = _make(
        const OAuthSignupOutcomeFailure(failure: AccountDisabledFailure()));
    await c.startGoogle();
    c.dismissError();
    expect(c.debugState, isA<OAuthSignupIdle>());
    c.dismissError(); // not an error: no-op
    expect(c.debugState, isA<OAuthSignupIdle>());
  });
}
