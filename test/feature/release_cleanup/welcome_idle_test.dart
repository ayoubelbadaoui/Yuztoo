// Release cleanup — the welcome screen redrew ~87 times per second forever
// (measured on the Galaxy A17 prod app: 436 frames in 5 idle seconds).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/role_selection/presentation/role_selection_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('ANIM-1 welcome screen stops redrawing once idle', (t) async {
    useGalaxyA17(t);
    await t.pumpWidget(ProviderScope(
      child: frenchApp(RoleSelectionScreen(onSelectRole: (_) {})),
    ));
    // The pulse may play as an entrance effect, then the screen settles.
    for (var i = 0; i < 24; i++) {
      await t.pump(const Duration(milliseconds: 500));
    }
    expect(t.binding.hasScheduledFrame, isFalse,
        reason: 'an endless animation keeps the GPU busy on an idle screen');
  });
}
