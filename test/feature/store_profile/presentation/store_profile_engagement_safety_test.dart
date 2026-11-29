// W08 step 2 — extracted engagement and safety widgets with explicit inputs.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart';
import 'package:flutter_yuztoo/feature/profile/domain/repositories/user_safety_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/application/providers.dart'
    show promotionEngagementMapProvider, togglePromotionLikeProvider;
import 'package:flutter_yuztoo/feature/store_profile/presentation/widgets/store_promotions_list.dart';
import 'package:flutter_yuztoo/feature/store_profile/presentation/widgets/store_safety_sheet.dart';

import 'store_profile_harness.dart';

class _Submits {
  final calls = <(ReportReason, String)>[];
  Result<Unit> next = const Right(unit);
  Future<Result<Unit>> call(ReportReason r, String m) async {
    calls.add((r, m));
    return next;
  }
}

Future<void> _openReportSheet(WidgetTester t, _Submits submits) async {
  // Phone-sized surface: the sheet is taller than the default 800x600 view.
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    home: Builder(
      builder: (ctx) => Scaffold(
        body: TextButton(
          onPressed: () => showModalBottomSheet<void>(
            context: ctx,
            isScrollControlled: true,
            builder: (_) => StoreReportSheet(onSubmit: submits.call),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

Finder get _send => find.text('Envoyer le signalement');

void main() {
  group('W08 report sheet', () {
    testWidgets('W08-S1 no reason → asks for one, nothing sent', (t) async {
      final submits = _Submits();
      await _openReportSheet(t, submits);
      await t.ensureVisible(_send);
      await t.tap(_send);
      await t.pump();
      expect(find.text('Choisissez un motif.'), findsOneWidget);
      expect(submits.calls, isEmpty);
    });

    testWidgets(
        'W08-S2 oversized details are capped at 500; success closes the sheet',
        (t) async {
      final submits = _Submits();
      await _openReportSheet(t, submits);
      await t.tap(find.text(ReportReason.spam.label));
      await t.enterText(find.byType(TextField), 'x' * 600);
      await t.ensureVisible(_send);
      await t.tap(_send);
      await t.pumpAndSettle();
      expect(submits.calls.single.$1, ReportReason.spam);
      expect(submits.calls.single.$2.length, 500);
      expect(find.text('Envoyer le signalement'), findsNothing);
      expect(find.text('Signalement envoyé. Notre équipe va l\'examiner.'),
          findsOneWidget);
    });

    testWidgets('W08-S3 failed submit keeps the sheet open with the error',
        (t) async {
      final submits = _Submits()
        ..next = const Left(UnexpectedFailure(message: 'Réseau indisponible'));
      await _openReportSheet(t, submits);
      await t.tap(find.text(ReportReason.fraud.label));
      await t.ensureVisible(_send);
      await t.tap(_send);
      await t.pumpAndSettle();
      expect(find.text('Réseau indisponible'), findsOneWidget);
      expect(_send, findsOneWidget);
    });
  });

  group('W08 promotions list likes', () {
    late List<Completer<bool?>> gates;
    Widget list() => ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => signedIn()),
            promotionEngagementMapProvider.overrideWith((ref, key) async => {}),
            togglePromotionLikeProvider.overrideWithValue(({
              required String merchantId,
              required String viewerId,
              required String promotionId,
            }) {
              final c = Completer<bool?>();
              gates.add(c);
              return c.future;
            }),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: StorePromotionsList(
                promotions: [promo()],
                onPromoTap: (_) {},
              ),
            ),
          ),
        );

    setUp(() => gates = []);

    testWidgets('W08-E1 like failure rolls back the optimistic heart',
        (t) async {
      await t.pumpWidget(list());
      await frames(t, 4);
      await t.tap(find.byIcon(Icons.favorite_border_rounded).last);
      await t.pump();
      expect(find.byIcon(Icons.favorite_rounded), findsWidgets);
      gates.single.complete(null); // repository failure
      await frames(t, 4);
      expect(find.byIcon(Icons.favorite_rounded), findsNothing);
    });

    testWidgets('W08-E2 a second tap during an in-flight like is ignored',
        (t) async {
      await t.pumpWidget(list());
      await frames(t, 4);
      await t.tap(find.byIcon(Icons.favorite_border_rounded).last);
      await t.pump();
      await t.tap(find.byIcon(Icons.favorite_rounded).last);
      await t.pump();
      expect(gates, hasLength(1));
      gates.single.complete(true);
      await frames(t, 4);
      expect(find.byIcon(Icons.favorite_rounded), findsWidgets);
    });
  });
}
