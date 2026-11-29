// W10 — FinalizeOAuthSignup: which check fails is passed through as is.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/auth_failure.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/create_user_document.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/finalize_oauth_signup.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/verify_email_available_for_signup.dart';
import 'package:flutter_yuztoo/feature/auth/signup/application/verify_phone_available_for_signup.dart';
import 'package:flutter_yuztoo/types.dart';

class _Email implements VerifyEmailAvailableForSignup {
  _Email(this.result, this.log);
  final Result<Unit> result;
  final List<String> log;
  @override
  Future<Result<Unit>> call({required String email}) async {
    log.add('email:$email');
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Phone implements VerifyPhoneAvailableForSignup {
  _Phone(this.result, this.log);
  final Result<Unit> result;
  final List<String> log;
  @override
  Future<Result<Unit>> call({required String phoneNumber}) async {
    log.add('phone:$phoneNumber');
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Create implements CreateUserDocument {
  _Create(this.result, this.log);
  final Result<Unit> result;
  final List<String> log;
  @override
  Future<Result<Unit>> call({
    required String uid,
    required String email,
    required String phone,
    required Map<String, bool> roles,
    String? firstName,
    String? lastName,
    String? displayName,
    String? photoUrl,
  }) async {
    log.add('create:$uid:$phone:$roles');
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const AppFailure _emailTaken = AuthUnexpectedFailure(message: 'email taken');
const AppFailure _phoneTaken = AuthUnexpectedFailure(message: 'phone taken');
const AppFailure _writeFailed = NetworkFailure();

Future<(Result<Unit>, List<String>)> _run({
  String? email = 'a@b.fr',
  String phone = ' +33612345678 ',
  Result<Unit> emailCheck = const Right(unit),
  Result<Unit> phoneCheck = const Right(unit),
  Result<Unit> create = const Right(unit),
}) async {
  final log = <String>[];
  final f = FinalizeOAuthSignup(
    verifyEmail: _Email(emailCheck, log),
    verifyPhone: _Phone(phoneCheck, log),
    createUserDocument: _Create(create, log),
  );
  final r = await f.call(
    authUser: AuthUser(id: 'u1', email: email),
    role: UserRole.client,
    phoneNumber: phone,
  );
  return (r, log);
}

void main() {
  test('no e-mail on the account: refused before any check', () async {
    final (r, log) = await _run(email: '  ');
    expect(r.leftOrNull, isA<AuthUnexpectedFailure>());
    expect(log, isEmpty);
  });

  test('e-mail taken: that failure, nothing written', () async {
    final (r, log) = await _run(emailCheck: const Left(_emailTaken));
    expect(identical(r.leftOrNull, _emailTaken), isTrue);
    expect(log, ['email:a@b.fr']);
  });

  test('phone taken (trimmed phone checked): that failure, nothing written',
      () async {
    final (r, log) = await _run(phoneCheck: const Left(_phoneTaken));
    expect(identical(r.leftOrNull, _phoneTaken), isTrue);
    expect(log, ['email:a@b.fr', 'phone:+33612345678']);
  });

  test('no phone (Apple): phone check skipped', () async {
    final (r, log) = await _run(phone: '');
    expect(r.isRight, isTrue);
    expect(log, [
      'email:a@b.fr',
      'create:u1::{client: true, merchant: false, provider: false}'
    ]);
  });

  test('profile write failure is passed through; success is Right(unit)',
      () async {
    final (ko, _) = await _run(create: const Left(_writeFailed));
    expect(identical(ko.leftOrNull, _writeFailed), isTrue);
    final (ok, log) = await _run();
    expect(ok.rightOrNull, unit);
    expect(log.last,
        'create:u1:+33612345678:{client: true, merchant: false, provider: false}');
  });
}
