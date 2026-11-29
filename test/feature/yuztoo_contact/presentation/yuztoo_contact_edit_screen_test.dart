// Characterization of the « Restons proches » editor's save action — it was
// moved into the State class (setState is protected; W4 analyzer warnings).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/yuztoo_contact/application/providers.dart';
import 'package:flutter_yuztoo/feature/yuztoo_contact/domain/entities/restons_proches_profile.dart';
import 'package:flutter_yuztoo/feature/yuztoo_contact/domain/repositories/restons_proches_repository.dart';
import 'package:flutter_yuztoo/feature/yuztoo_contact/presentation/yuztoo_contact_edit_screen.dart';

class _Repo implements RestonsProchesRepository {
  final saved = <RestonsProchesProfile>[];
  @override
  Future<Result<RestonsProchesProfile>> saveProfile(
      RestonsProchesProfile p) async {
    saved.add(p);
    return Right(p);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _initial = RestonsProchesProfile(
  merchantId: 'm1',
  ownerUid: 'o1',
  personName: 'Pascal',
  roleTitle: 'Fondateur',
  bio: 'Bonjour',
  email: 'contact@yuztoo.com',
);

/// The field currently holding [value] (its hint can hold the same text).
Finder _fieldWithValue(String value) => find.byWidgetPredicate(
    (w) => w is TextField && w.controller?.text == value);

Future<_Repo> _pump(WidgetTester tester) async {
  final repo = _Repo();
  await tester.pumpWidget(ProviderScope(
    overrides: [restonsProchesRepositoryProvider.overrideWithValue(repo)],
    child: const MaterialApp(home: YuztooContactEditScreen(initial: _initial)),
  ));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('Enregistrer saves the edited profile', (tester) async {
    final repo = await _pump(tester);
    await tester.enterText(_fieldWithValue('Pascal'), 'Ayoub');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(repo.saved, hasLength(1));
    expect(repo.saved.single.personName, 'Ayoub');
    expect(repo.saved.single.email, 'contact@yuztoo.com');
  });

  testWidgets('invalid e-mail is refused without saving', (tester) async {
    final repo = await _pump(tester);
    final email = _fieldWithValue('contact@yuztoo.com');
    await tester.scrollUntilVisible(email, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.enterText(email, 'pas-un-email');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(repo.saved, isEmpty);
    expect(find.text('Adresse e-mail invalide.'), findsOneWidget);
  });
}
