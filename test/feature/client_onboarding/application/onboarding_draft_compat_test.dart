// W07 — onboarding drafts saved by the pre-migration app (literal JSON in the
// exact v1 format) must still restore, per account, with purged photos dropped.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/client_onboarding/application/client_onboarding_draft.dart';
import 'package:flutter_yuztoo/feature/client_onboarding/infrastructure/shared_prefs_client_onboarding_draft_store.dart';
import 'package:flutter_yuztoo/feature/merchant_onboarding/application/merchant_onboarding_draft.dart';
import 'package:flutter_yuztoo/feature/merchant_onboarding/infrastructure/shared_prefs_merchant_onboarding_draft_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Store access (the only lines that differ before/after the port move) ───
Future<ClientOnboardingDraft?> loadClient(String uid) =>
    const SharedPrefsClientOnboardingDraftStore().load(uid);
Future<MerchantOnboardingDraft?> loadMerchant(String uid) =>
    const SharedPrefsMerchantOnboardingDraftStore().load(uid);
// ────────────────────────────────────────────────────────────────────────────

const _clientV1 = '{"v":1,"step":2,"first_name":"Sara","last_name":"Test",'
    '"dob":"1990-05-01T00:00:00.000","city":"Héricourt",'
    '"commune":{"name":"Héricourt","insee_code":"70285","postal_codes":["70400"],'
    '"size":"town","department_code":"70","epci_code":"247000722",'
    '"source":"geo.api.gouv.fr"},"image":"/nonexistent/purged.jpg"}';

String _merchantV1(String imagePath) =>
    '{"v":1,"step":3,"skip":false,"data":{"owner_first_name":"Ali",'
    '"full_name":"Boulangerie du Coin","city":"Belfort",'
    '"commune":{"name":"Belfort","department_code":"90","size":"city",'
    '"source":"geo.api.gouv.fr"},"image_path":"$imagePath",'
    '"banner_image_path":"/nonexistent/banner.png","address":"1 rue X",'
    '"category_id":"bouche","subcategory_title":"Boulangerie & Pâtisserie",'
    '"hours":{"mon":{"open":"08:00","close":"18:00"}},"merchant_type":"b2c"}}';

void main() {
  test('W07-C5 client v1 draft restores; purged photo dropped; other account empty',
      () async {
    SharedPreferences.setMockInitialValues(
        {'client_onboarding_draft_u1': _clientV1});
    final d = (await loadClient('u1'))!;
    expect(d.step, 2);
    expect(d.firstName, 'Sara');
    expect(d.lastName, 'Test');
    expect(d.dateOfBirth, DateTime(1990, 5, 1));
    expect(d.city, 'Héricourt');
    expect(d.commune!.departmentCode, '70');
    expect(d.commune!.epciCode, '247000722');
    expect(d.localImagePath, isNull, reason: 'purged temp photo is dropped');
    expect(d.resumeStep(3), 2);
    expect(await loadClient('u2'), isNull, reason: 'per-account key');
  });

  test('W07-C6 client v1 draft with an existing photo keeps it', () async {
    final photo = File('${Directory.systemTemp.path}/w07_client_photo.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    addTearDown(() => photo.existsSync() ? photo.deleteSync() : null);
    SharedPreferences.setMockInitialValues({
      'client_onboarding_draft_u1':
          _clientV1.replaceFirst('/nonexistent/purged.jpg', photo.path),
    });
    expect((await loadClient('u1'))!.localImagePath, photo.path);
  });

  test('W07-C7 merchant v1 draft restores; purged banner dropped, logo kept; '
      'other account empty', () async {
    final logo = File('${Directory.systemTemp.path}/w07_logo.png')
      ..writeAsBytesSync([1]);
    addTearDown(() => logo.existsSync() ? logo.deleteSync() : null);
    SharedPreferences.setMockInitialValues(
        {'merchant_onboarding_draft_m1': _merchantV1(logo.path)});
    final d = (await loadMerchant('m1'))!;
    expect(d.step, 3);
    expect(d.skipPersonalInfo, isFalse);
    expect(d.data.ownerFirstName, 'Ali');
    expect(d.data.fullName, 'Boulangerie du Coin');
    expect(d.data.city, 'Belfort');
    expect(d.data.commune!.departmentCode, '90');
    expect(d.data.address, '1 rue X');
    expect(d.data.categoryId, 'bouche');
    expect(d.data.subcategoryTitle, 'Boulangerie & Pâtisserie');
    expect(d.data.hoursJson, {'mon': {'open': '08:00', 'close': '18:00'}});
    expect(d.data.merchantType, 'b2c');
    expect(d.data.imagePath, logo.path);
    expect(d.data.bannerImagePath, isNull);
    expect(d.resumeStep(skipPersonalInfo: false, totalSteps: 8), 3);
    expect(d.resumeStep(skipPersonalInfo: true, totalSteps: 8), 0);
    expect(await loadMerchant('m2'), isNull);
  });

  test('W07-C8 corrupt / foreign values → no draft', () async {
    SharedPreferences.setMockInitialValues({
      'client_onboarding_draft_u1': '{not json',
      'merchant_onboarding_draft_m1': '{"v":1,"step":"3","data":{}}',
    });
    expect(await loadClient('u1'), isNull);
    expect(await loadMerchant('m1'), isNull);
  });
}
