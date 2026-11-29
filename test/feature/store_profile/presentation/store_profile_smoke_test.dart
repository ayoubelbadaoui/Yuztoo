import 'package:flutter_test/flutter_test.dart';

import 'store_profile_harness.dart';

void main() {
  testWidgets('harness smoke: real screen renders the merchant', (t) async {
    final h = StoreProfileHarness();
    await t.pumpWidget(h.app());
    await frames(t);
    expect(find.text('Boulangerie du Coin'), findsWidgets);
  });
}
