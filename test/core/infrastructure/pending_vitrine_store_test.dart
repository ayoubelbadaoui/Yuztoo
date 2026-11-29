import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/infrastructure/pending_vitrine_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final t0 = DateTime(2026, 11, 29, 12);
  PendingVitrineStore at(DateTime now) => PendingVitrineStore(now: () => now);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('keys and timestamp format are the persisted contract', () async {
    await at(t0).save('shopA1');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('yuztoo.pending_vitrine_merchant_id'), 'shopA1');
    expect(prefs.getInt('yuztoo.pending_vitrine_recorded_at_ms'),
        t0.millisecondsSinceEpoch);
  });

  test('fresh until 24h, then expired and removed', () async {
    await at(t0).save('shopA1');
    expect(await at(t0.add(const Duration(hours: 24))).readFresh(), 'shopA1');
    expect(await at(t0.add(const Duration(hours: 24, seconds: 1))).readFresh(),
        isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('a timestamp in the future counts as expired', () async {
    await at(t0).save('shopA1');
    expect(
        await at(t0.subtract(const Duration(minutes: 1))).readFresh(), isNull);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });

  test('missing timestamp = epoch = expired; clear removes both keys',
      () async {
    SharedPreferences.setMockInitialValues(
        {'yuztoo.pending_vitrine_merchant_id': 'shopA1'});
    expect(await at(t0).readFresh(), isNull);
    await at(t0).save('shopB2');
    await at(t0).clear();
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });
}
