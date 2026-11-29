import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/app/application/session_route_resolver.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/user_profile_basics.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/repositories/session_role_store.dart';
import 'package:flutter_yuztoo/types.dart';

class _Store implements SessionRoleStore {
  UserRole? last;
  @override
  Future<UserRole?> readLastSelectedRole({String? userId}) async => last;
  @override
  Future<void> saveLastSelectedRole(UserRole role, {String? userId}) async =>
      last = role;
}

class _World {
  final effects = <String>[];
  final store = _Store();

  /// Role read answers, one per call (last one repeats). A `null` entry is
  /// "no role"; [never] makes the read hang (timeout).
  List<Object?> roleAnswers = [UserRole.client];
  int roleReads = 0;
  Object? basics; // UserProfileBasics, null, or never
  Map<String, bool>? roles = const {'client': true};
  bool linked = false;
  bool clientDone = false;
  bool merchantDone = false;
  bool pending = false;
  UserRole? shellRole;
  bool Function() current = () => true;
  Object? rolesError;

  static const never = Object();

  Future<Result<T>> _answer<T>(Object? a) {
    if (identical(a, never)) return Completer<Result<T>>().future;
    return Future.value(Right(a as T));
  }

  SessionRouteResolver resolver() => SessionRouteResolver(
        readRole: (_) {
          final a = roleAnswers[roleReads.clamp(0, roleAnswers.length - 1)];
          roleReads++;
          return _answer<UserRole?>(a);
        },
        readProfileBasics: (_) => _answer<UserProfileBasics?>(basics),
        readRoles: (_) async {
          if (rolesError != null) throw rolesError!;
          return Right(roles);
        },
        hasLinkedMerchantAccount: () async => linked,
        clientOnboardingCompleted: (_) async => clientDone,
        merchantOnboardingCompleted: (_) async => merchantDone,
        roleStore: store,
        clearPushToken: (uid) async => effects.add('clearToken:$uid'),
        signOut: () async => effects.add('signOut'),
      );

  Future<SessionRoute> resolve({
    Map<String, bool>? userRoles,
    UserRole? fresh,
  }) =>
      resolver().resolve(
        AuthUser(id: 'u1', email: 'u1@x.fr', roles: userRoles),
        isCurrent: () => current(),
        hints: SessionRoutingHints(
          freshOAuthRole: fresh,
          profilePending: () => pending,
          shellRole: () => shellRole,
          intendedOAuthRole: () => null,
          clearProfilePending: () => effects.add('clearPending'),
          clearRoutingHints: () => effects.add('clearHints'),
        ),
      );
}

Matcher _dest(ScreenId screen, UserRole role, {bool dual = false}) =>
    isA<SessionDestination>()
        .having((d) => d.screen, 'screen', screen)
        .having((d) => d.role, 'role', role)
        .having((d) => d.dualProfile, 'dualProfile', dual);

void main() {
  test('client: onboarding first, then home', () async {
    final w = _World();
    expect(
        await w.resolve(), _dest(ScreenId.clientOnboarding, UserRole.client));
    w.clientDone = true;
    expect(await w.resolve(), _dest(ScreenId.clientHome, UserRole.client));
    expect(w.effects, isEmpty);
  });

  test('merchant: profile form until onboarding is done', () async {
    final w = _World()
      ..roleAnswers = [UserRole.merchant]
      ..roles = const {'merchant': true};
    expect(await w.resolve(),
        _dest(ScreenId.merchantProfileForm, UserRole.merchant));
    w.merchantDone = true;
    expect(await w.resolve(),
        _dest(ScreenId.merchantStorefront, UserRole.merchant));
  });

  test('dual profile: from auth roles or a linked merchant; last shell wins',
      () async {
    final w = _World()..clientDone = true;
    expect(await w.resolve(userRoles: const {'client': true, 'merchant': true}),
        _dest(ScreenId.clientHome, UserRole.client, dual: true));
    w
      ..linked = true
      ..store.last = UserRole.merchant
      ..merchantDone = true;
    expect(await w.resolve(),
        _dest(ScreenId.merchantStorefront, UserRole.merchant));
  });

  test('role appears on a retry (150 ms later)', () {
    fakeAsync((async) {
      final w = _World()..roleAnswers = [null, UserRole.client];
      SessionRoute? r;
      w.resolve().then((v) => r = v);
      async.elapse(const Duration(milliseconds: 149));
      expect(r, isNull);
      async.elapse(const Duration(milliseconds: 1));
      async.flushMicrotasks();
      expect(r, _dest(ScreenId.clientOnboarding, UserRole.client));
      expect(w.roleReads, 2);
    });
  });

  test(
      'definitive "no profile": pending + hints cleared, token cleared '
      'BEFORE sign-out', () async {
    final w = _World()
      ..roleAnswers = [null]
      ..basics = null;
    expect(await w.resolve(), isA<SessionDenied>());
    expect(
        w.effects, ['clearPending', 'clearHints', 'clearToken:u1', 'signOut']);
  });

  test('profile still being written (OAuth / OTP) → completion, no sign-out',
      () async {
    final w = _World()
      ..roleAnswers = [null]
      ..basics = null
      ..pending = true;
    expect(await w.resolve(), isA<SessionNeedsProfileCompletion>());
    expect(w.effects, isEmpty);
  });

  test('timeouts are inconclusive: cached role, never a sign-out', () {
    fakeAsync((async) {
      final w = _World()
        ..roleAnswers = [_World.never]
        ..basics = _World.never
        ..store.last = UserRole.client;
      SessionRoute? r;
      w.resolve().then((v) => r = v);
      async.elapse(const Duration(minutes: 1));
      expect(r, _dest(ScreenId.clientOnboarding, UserRole.client));
      expect(w.effects, isEmpty);
    });
  });

  test('fresh Google/Apple profile: 10 role reads, then the intended role', () {
    fakeAsync((async) {
      final w = _World()
        ..roleAnswers = [null]
        ..basics = null;
      SessionRoute? r;
      w.resolve(fresh: UserRole.merchant).then((v) => r = v);
      async.elapse(const Duration(minutes: 1));
      expect(r, _dest(ScreenId.merchantProfileForm, UserRole.merchant));
      expect(w.roleReads, 10);
      expect(w.effects, isEmpty);
    });
  });

  test('first open, nothing cached: polls 3 s for the role to appear', () {
    fakeAsync((async) {
      final w = _World()
        ..roleAnswers = [null, null, null, null, null, UserRole.client]
        ..basics = _World.never; // inconclusive: no sign-out path
      SessionRoute? r;
      w.resolve().then((v) => r = v);
      async.elapse(const Duration(minutes: 1));
      expect(r, _dest(ScreenId.clientOnboarding, UserRole.client));
    });
  });

  group('a resolution that is no longer current stops with no side effect', () {
    test('after the role read', () async {
      final w = _World();
      w.current = () => w.roleReads == 0;
      expect(await w.resolve(), isA<SessionSuperseded>());
      expect(w.effects, isEmpty);
    });

    test('between token cleanup and sign-out', () async {
      final w = _World()
        ..roleAnswers = [null]
        ..basics = null;
      w.current = () => !w.effects.contains('clearToken:u1');
      expect(await w.resolve(), isA<SessionSuperseded>());
      expect(w.effects, isNot(contains('signOut')));
    });
  });

  test('unexpected failure fails closed: token, then sign-out', () async {
    final w = _World()..rolesError = StateError('boom');
    expect(await w.resolve(), isA<SessionDenied>());
    expect(w.effects, ['clearToken:u1', 'signOut']);
  });
}
