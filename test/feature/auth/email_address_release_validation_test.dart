// W04 — EmailAddress validates with an `assert`, which release builds strip.
// Every production construction must therefore check EmailAddress.isValid
// first. These cases pin that: invalid input is rejected and the repository
// (where an EmailAddress would be built) is never reached.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/repositories/auth_repository.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/value_objects/email_address.dart';
import 'package:flutter_yuztoo/feature/auth/login/application/send_password_reset_email.dart';
import 'package:flutter_yuztoo/feature/auth/login/application/sign_in_with_email_password.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/signup_with_email.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/verify_phone_and_create_user.dart';

class _UnreachableRepo implements AuthRepository {
  int calls = 0;
  @override
  dynamic noSuchMethod(Invocation i) {
    calls++;
    throw StateError('repository reached with invalid email: ${i.memberName}');
  }
}

const _invalid = ['', '   ', 'not-an-email', 'a@b', 'a b@c.fr', '@x.fr'];

void main() {
  group('W04 EmailAddress release validation paths', () {
    test('W04-E-C0 isValid rejects the invalid samples, accepts a real one', () {
      for (final e in _invalid) {
        expect(EmailAddress.isValid(e), isFalse, reason: '"$e"');
      }
      expect(EmailAddress.isValid('  sara@yuztoo.fr '), isTrue);
    });

    for (final e in _invalid) {
      test('W04-E-C1 [$e] every use case rejects before building EmailAddress',
          () async {
        final repo = _UnreachableRepo();
        final results = [
          await SignupWithEmail(repo)(email: e, password: 'Str0ng!Pass'),
          await VerifyPhoneAndCreateUser(repo)(
              verificationId: 'v', smsCode: '123456', email: e,
              password: 'Str0ng!Pass'),
          await SignInWithEmailPassword(repo)(email: e, password: 'x'),
          await SendPasswordResetEmail(repo)(email: e),
        ];
        expect(results.every((r) => r.isLeft), isTrue);
        expect(repo.calls, 0);
      });
    }
  });
}
