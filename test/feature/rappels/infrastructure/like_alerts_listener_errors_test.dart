// Audit A05 — a failing Firestore listener behind the merchant's like alerts
// (Aperçu) must reach the stream as an error, never escape as an uncaught
// zone error (which Crashlytics records as a fatal).
//
// Real FirestoreMerchantLikeAlertsRepository; Firestore is mocked so each
// of its three listeners (merchant doc, promotion likes, news likes) can fail.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/rappels/infrastructure/firestore_merchant_like_alerts_repository.dart';
import 'package:mocktail/mocktail.dart';

class _Fs extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
class _Col extends Mock implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _Query extends Mock implements Query<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _Doc extends Mock implements DocumentReference<Map<String, dynamic>> {}

const _m = 'm1';

class _Harness {
  _Harness() {
    final merchants = _Col();
    final merchantDoc = _Doc();
    when(() => fs.collection('merchants')).thenReturn(merchants);
    when(() => merchants.doc(_m)).thenReturn(merchantDoc);
    when(() => merchantDoc.snapshots()).thenAnswer((_) => merchant.stream);
    for (final (path, controller) in [
      ('merchants/$_m/promotion_likes', promoLikes),
      ('merchants/$_m/news_photo_likes', newsLikes),
    ]) {
      final col = _Col();
      final ordered = _Query();
      final limited = _Query();
      when(() => fs.collection(path)).thenReturn(col);
      when(() => col.orderBy('created_at', descending: true))
          .thenReturn(ordered);
      when(() => ordered.limit(any())).thenReturn(limited);
      when(() => limited.snapshots()).thenAnswer((_) => controller.stream);
    }
  }

  final fs = _Fs();
  final merchant = StreamController<DocumentSnapshot<Map<String, dynamic>>>();
  final promoLikes = StreamController<QuerySnapshot<Map<String, dynamic>>>();
  final newsLikes = StreamController<QuerySnapshot<Map<String, dynamic>>>();
}

/// Subscribes to the real repository stream, makes [fail] emit a Firestore
/// error, and reports what reached the stream vs. the zone.
Future<({List<Object> streamErrors, List<Object> uncaught})> _run(
    void Function(_Harness h, Object error) fail) async {
  final streamErrors = <Object>[];
  final uncaught = <Object>[];
  final done = Completer<void>();
  runZonedGuarded(() async {
    final h = _Harness();
    final sub = FirestoreMerchantLikeAlertsRepository(firestore: h.fs)
        .watchUnseenLikeAlerts(_m)
        .listen((_) {}, onError: (Object e) => streamErrors.add(e));
    fail(
        h,
        FirebaseException(
            plugin: 'cloud_firestore', code: 'permission-denied'));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    done.complete();
  }, (e, _) {
    uncaught.add(e);
    if (!done.isCompleted) done.complete();
  });
  await done.future;
  return (streamErrors: streamErrors, uncaught: uncaught);
}

void main() {
  group('A05 like-alert listener failure stays inside the stream', () {
    final cases = <String, void Function(_Harness, Object)>{
      'merchant document': (h, e) => h.merchant.addError(e),
      'promotion likes': (h, e) => h.promoLikes.addError(e),
      'news photo likes': (h, e) => h.newsLikes.addError(e),
    };
    for (final MapEntry(key: name, value: fail) in cases.entries) {
      test('A05 $name listener fails → stream error, no uncaught error',
          () async {
        final r = await _run(fail);
        expect(r.uncaught, isEmpty,
            reason: 'an uncaught listener error is a Crashlytics fatal');
        expect(r.streamErrors, hasLength(1));
        expect(r.streamErrors.single, isA<FirebaseException>());
      });
    }
  });
}
