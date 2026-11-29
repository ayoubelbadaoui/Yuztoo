// Production shell harness (W09): pumps the real YuztooApp / _RootShell.
//
// Firebase core is mocked (setupFirebaseCoreMocks) so the shell's SDK calls
// resolve; auth is a real AuthController fed by a test-controlled stream;
// signup checks and phone-code sending are faked.
import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/infrastructure/ble_proximity_notifier.dart';
import 'package:flutter_yuztoo/core/infrastructure/firebase_providers.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/auth_controller.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/use_cases/reload_current_user_profile.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/use_cases/sign_out.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/use_cases/watch_auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/user_profile_basics.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/repositories/auth_repository.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/repositories/user_repository.dart';
import 'package:flutter_yuztoo/feature/auth/core/infrastructure/user_repository_provider.dart';
import 'package:flutter_yuztoo/types.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/providers.dart';
import 'package:flutter_yuztoo/feature/client_notification/infrastructure/fcm_token_service.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/verify_email_available_for_signup.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/verify_phone_available_for_signup.dart';
import 'package:flutter_yuztoo/feature/force_update/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart'
    show hasLinkedMerchantAccountProvider;
import 'package:flutter_yuztoo/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> initShellTestFirebase() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  await Firebase.initializeApp();
}

/// Ordered side effects across fakes (e.g. token cleared before sign-out).
typedef SideEffects = List<String>;

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository(this.effects);
  final SideEffects effects;
  final authEvents = StreamController<Result<AuthUser?>>.broadcast();
  int signOutCalls = 0;
  final sentCodes = <String>[];

  void emitSignedOut() => authEvents.add(const Right(null));
  void emitUser(String uid, {Map<String, bool>? roles}) => authEvents.add(Right(
      AuthUser(id: uid, email: '$uid@x.fr', roles: roles ?? const {'client': true})));

  @override
  Stream<Result<AuthUser?>> watchAuthState() => authEvents.stream;
  @override
  Future<Result<Unit>> signOut() async {
    signOutCalls++;
    effects.add('signOut');
    authEvents.add(const Right(null));
    return const Right(unit);
  }

  @override
  Future<Result<AuthUser?>> reloadCurrentUserProfile() async => const Right(null);
  @override
  Future<Result<String>> sendPhoneVerification({required String phoneNumber}) async {
    sentCodes.add(phoneNumber);
    return const Right('verification-1');
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Role lookups are held open per uid until [releaseRole] (controlled
/// events instead of wall-clock waits).
class FakeUserRepository implements UserRepository {
  final _roleGates = <String, Completer<UserRole?>>{};
  final roleLookups = <String>[];

  Completer<UserRole?> _gate(String uid) =>
      _roleGates.putIfAbsent(uid, Completer<UserRole?>.new);

  void releaseRole(String uid, UserRole? role) {
    final g = _gate(uid);
    if (!g.isCompleted) g.complete(role);
  }

  @override
  Future<Result<UserRole?>> getUserRole(String uid) async {
    roleLookups.add(uid);
    return Right(await _gate(uid).future);
  }

  /// Only reached when the role read returned nothing: no profile.
  @override
  Future<Result<UserProfileBasics?>> getUserProfileBasics(String uid) async =>
      const Right(null);
  @override
  Future<Result<Map<String, bool>?>> getUserRoles(String uid) async =>
      const Right({'client': true});
  bool onboardingDone = false;
  bool merchantOnboardingDone = false;
  @override
  Future<Result<bool?>> isClientOnboardingCompleted(String uid) async =>
      Right(onboardingDone);
  @override
  Future<Result<bool?>> isMerchantOnboardingCompleted(String uid) async =>
      Right(merchantOnboardingDone);
  @override
  Future<Result<Unit>> patchUserDocument(String uid) async => const Right(unit);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// BLE without radios: records starts / stops / re-arms; detections are
/// pushed by the test.
class FakeBleProximity extends BleProximityNotifier {
  FakeBleProximity(this.effects) : super(firestore: FakeFirebaseFirestore());
  final SideEffects effects;
  final _detections = StreamController<BleClientDetection>.broadcast();

  void detect(String clientId) =>
      _detections.add(BleClientDetection(clientId: clientId));
  @override
  Stream<BleClientDetection> get detections => _detections.stream;
  @override
  Future<void> startAsMerchant() async => effects.add('ble:merchant');
  @override
  Future<void> startAsClient(String uid) async => effects.add('ble:client');
  @override
  Future<void> stop() async => effects.add('ble:stop');
  @override
  void resetAfterDetection() => effects.add('ble:reset');
}

/// The real service talks to FirebaseMessaging + Firestore (no backend here).
class FakeFcmTokenService implements FcmTokenService {
  FakeFcmTokenService(this.effects);
  final SideEffects effects;
  @override
  Future<void> registerToken(String userId) async =>
      effects.add('registerToken:$userId');
  @override
  Future<void> clearToken(String userId) async =>
      effects.add('clearToken:$userId');
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _EmailAvailable implements VerifyEmailAvailableForSignup {
  @override
  Future<Result<Unit>> call({required String email}) async => const Right(unit);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _PhoneAvailable implements VerifyPhoneAvailableForSignup {
  @override
  Future<Result<Unit>> call({required String phoneNumber}) async =>
      const Right(unit);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class ShellHarness {
  ShellHarness({this.extraOverrides = const []});

  final List<Override> extraOverrides;
  final SideEffects effects = [];
  late final auth = FakeAuthRepository(effects);
  final users = FakeUserRepository();
  late final fcm = FakeFcmTokenService(effects);
  final firestore = FakeFirebaseFirestore();
  late final ble = FakeBleProximity(effects);

  Widget app() => ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          userRepositoryProvider.overrideWithValue(users),
          authControllerProvider.overrideWith((ref) => AuthController(
                signOut: SignOut(auth),
                watchAuthState: WatchAuthState(auth),
                reloadCurrentUserProfile: ReloadCurrentUserProfile(auth),
              )),
          forceUpdateDecisionProvider
              .overrideWithValue(const AsyncValue.loading()),
          verifyEmailAvailableForSignupProvider
              .overrideWithValue(_EmailAvailable()),
          verifyPhoneAvailableForSignupProvider
              .overrideWithValue(_PhoneAvailable()),
          // Real one reads merchants/{uid} from Firestore (no backend here).
          hasLinkedMerchantAccountProvider.overrideWith((ref) async => false),
          fcmTokenServiceProvider.overrideWithValue(fcm),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          bleProximityProvider.overrideWith((ref) => ble),
          ...extraOverrides,
        ],
        child: const YuztooApp(),
      );

  Future<void> boot(WidgetTester t, {Map<String, Object> prefs = const {}})
      async {
    // Returning install: the one-shot deferred install-link check is done
    // (its clipboard read never answers under the test binding).
    SharedPreferences.setMockInitialValues(
        {'deferred_vitrine_link_checked_v1': true, ...prefs});
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(app());
    await t.pump();
  }
}

/// app_links platform channels: a cold-start link that the plugin delivers
/// on its stream at subscription AND from getInitialLink() (app_links ≥ 6:
/// "both streams handle initial and further links").
class FakeAppLinks {
  FakeAppLinks(WidgetTester t, {this.streamLink}) : _t = t {
    final m = t.binding.defaultBinaryMessenger;
    m.setMockMethodCallHandler(_method, (call) async {
      calls.add(call.method);
      if (call.method == 'getInitialLink') return initialLink.future;
      return null;
    });
    m.setMockStreamHandler(
      _events,
      MockStreamHandler.inline(onListen: (_, sink) {
        _sink = sink;
        if (streamLink != null) sink.success(streamLink);
      }),
    );
    addTearDown(() {
      m.setMockMethodCallHandler(_method, null);
      m.setMockStreamHandler(_events, null);
    });
  }

  static const _method = MethodChannel('com.llfbandit.app_links/messages');
  static const _events = EventChannel('com.llfbandit.app_links/events');
  final WidgetTester _t;
  final String? streamLink;
  final initialLink = Completer<String?>();
  final calls = <String>[];
  MockStreamHandlerEventSink? _sink;

  /// A warm link (app already running).
  void emit(String url) => _sink?.success(url);
  WidgetTester get tester => _t;
}

Future<void> settle(WidgetTester t, [int n = 15]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

List<String> visibleTexts(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data)
    .whereType<String>()
    .toList();
