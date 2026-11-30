// Release cleanup — account deletion failed with `unauthenticated` for 2 prod
// users (1.0.10, Crashlytics 865406d4…): the purgeAccount callable got no
// valid ID token and the user was told to sign out and back in. The token is
// now refreshed once and the call retried.
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/repositories/auth_repository.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/delete_account_exception.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/providers.dart';

class _Repo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

FirebaseFunctionsException _unauth() =>
    FirebaseFunctionsException(code: 'unauthenticated', message: 'UNAUTHENTICATED');

void main() {
  test('DEL-1 stale token: refresh once, retry, account deleted', () async {
    var purges = 0, refreshes = 0, signOuts = 0;
    final delete = DeleteCurrentUser(
      _Repo(),
      onSignedOut: () async => signOuts++,
      callPurgeAccount: () async {
        purges++;
        if (purges == 1) throw _unauth();
      },
      refreshIdToken: () async {
        refreshes++;
        return true;
      },
    );

    await delete();

    expect(purges, 2);
    expect(refreshes, 1);
    expect(signOuts, 1);
  });

  test('control: still unauthenticated after refresh → the re-login message',
      () async {
    var purges = 0;
    final delete = DeleteCurrentUser(
      _Repo(),
      onSignedOut: () async {},
      callPurgeAccount: () async {
        purges++;
        throw _unauth();
      },
      refreshIdToken: () async => true,
    );

    await expectLater(
      delete(),
      throwsA(isA<DeleteAccountException>().having(
          (e) => e.message, 'message', contains('Session expirée'))),
    );
    expect(purges, 2, reason: 'one retry only');
  });

  test('control: signed out (no token to refresh) → no retry', () async {
    var purges = 0;
    final delete = DeleteCurrentUser(
      _Repo(),
      onSignedOut: () async {},
      callPurgeAccount: () async {
        purges++;
        throw _unauth();
      },
      refreshIdToken: () async => false,
    );
    await expectLater(delete(), throwsA(isA<DeleteAccountException>()));
    expect(purges, 1);
  });
}
