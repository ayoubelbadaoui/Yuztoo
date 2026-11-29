// W10 — Either projections, characterized before switching them to patterns.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';

void main() {
  test('Left: fold left, isLeft, leftOrNull value, rightOrNull null', () {
    const Either<String, int> e = Left('boom');
    expect(e.fold((l) => 'L:$l', (r) => 'R:$r'), 'L:boom');
    expect((e.isLeft, e.isRight), (true, false));
    expect(e.leftOrNull, 'boom');
    expect(e.rightOrNull, isNull);
  });

  test('Right: fold right, isRight, rightOrNull value, leftOrNull null', () {
    const Either<String, int> e = Right(7);
    expect(e.fold((l) => 'L:$l', (r) => 'R:$r'), 'R:7');
    expect((e.isLeft, e.isRight), (false, true));
    expect(e.leftOrNull, isNull);
    expect(e.rightOrNull, 7);
  });

  test('nullable payloads: a Right(null) is still a Right', () {
    const Either<String, int?> e = Right(null);
    expect(e.isRight, isTrue);
    expect(e.rightOrNull, isNull);
    expect(e.fold((_) => 'L', (r) => 'R:$r'), 'R:null');
    const Either<String?, int> l = Left(null);
    expect(l.isLeft, isTrue);
    expect(l.leftOrNull, isNull);
  });

  test('projections read through the static type (Result / supertype)', () {
    const Result<int> ok = Right(1);
    const Result<int> ko = Left(UnexpectedFailure());
    expect(ok.successOrNull, 1);
    expect(ko.successOrNull, isNull);
    expect(ko.leftOrNull, isA<UnexpectedFailure>());
    const Either<Object, Object> widened = ok;
    expect(widened.rightOrNull, 1);
  });

  test('exhaustive patterns over Either', () {
    String describe(Either<String, int> e) => switch (e) {
          Left(:final value) => 'L:$value',
          Right(:final value) => 'R:$value',
        };
    expect(describe(const Left('x')), 'L:x');
    expect(describe(const Right(2)), 'R:2');
  });
}
