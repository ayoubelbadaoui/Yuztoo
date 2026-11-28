import 'package:flutter_yuztoo/core/domain/entities/french_commune.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/merchant/application/use_cases/update_storefront.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/loyalty_program_config.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/mobility_accessibility.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant_storefront_link.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/merchant_failure.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/repositories/merchant_updater.dart';
import 'package:flutter_yuztoo/feature/storage/application/use_cases/upload_banner.dart';
import 'package:flutter_yuztoo/feature/storage/application/use_cases/upload_logo.dart';
import 'package:flutter_yuztoo/feature/storage/domain/repositories/storage_repository.dart';

/// Fake storage repo: upload returns fixed URLs for logo and banner.
class _FakeStorageRepository implements StorageRepository {
  @override
  Future<Result<String>> uploadImage({
    required String filePath,
    required String storagePath,
  }) async {
    if (storagePath.contains('banner')) {
      return const Right('https://storage.example.com/merchants/m1/banner.png');
    }
    return const Right('https://storage.example.com/merchants/m1/logo.png');
  }

  @override
  Future<Result<Unit>> deleteImage(String storagePath) async {
    return const Right(unit);
  }
}

/// Fake merchant repo: records updateMerchant calls so we can assert logo_url was passed.
/// Update-only double: implements exactly the capability UpdateStorefront
/// consumes (W05) — no dummy reads, creates or gratification writes.
class _FakeMerchantRepositoryForUpdate implements MerchantUpdater {
  int updateCalls = 0;
  String? lastLogoUrl;
  String? lastMerchantId;
  bool shouldFailUpdate = false;

  @override
  Future<Result<Merchant>> updateMerchant({
    required String merchantId,
    String? displayName,
    String? description,
    List<String>? categories,
    String? logoUrl,
    String? phone,
    String? email,
    String? address,
    String? city,
    String? websiteUrl,
    String? bannerUrl,
    List<String>? newsImageUrls,
    String? status,
    Map<String, dynamic>? hours,
    String? welcomeGiftDescription,
    bool? rappelsAutoClientValidation,
    bool? rappelsAutoPassageValidation,
    bool? passageCooldownEnabled,
    LoyaltyProgramConfig? loyaltyProgram,
    bool? messagingEnabled,
    bool? notificationsAutoEnabled,
    bool? galerieEnabled,
    bool? loyaltyEnabledStandalone,
    String? merchantType,
    String? categoryId,
    String? subcategoryTitle,
    bool clearCityField = false,
    FrenchCommune? commune,
    List<MerchantStorefrontLink>? storefrontLinks,
    MobilityAccessibility? mobilityAccessibility,
  }) async {
    updateCalls++;
    lastMerchantId = merchantId;
    lastLogoUrl = logoUrl;
    if (shouldFailUpdate) {
      return const Left(MerchantUnexpectedFailure(message: 'Firestore error'));
    }
    final updated = Merchant(
      id: merchantId,
      ownerUid: merchantId,
      name: displayName ?? 'Store',
      email: 'test@test.com',
      phone: phone ?? '+33123456789',
      city: 'Paris',
      address: address,
      displayName: displayName,
      description: description,
      categories: categories,
      logoUrl: logoUrl,
      websiteUrl: websiteUrl,
      bannerUrl: bannerUrl,
      hours: hours,
    );
    return Right(updated);
  }
}

void main() {
  group('UpdateStorefront', () {
    late _FakeMerchantRepositoryForUpdate merchantRepo;
    late UploadLogo uploadLogoUseCase;
    late UploadBanner uploadBannerUseCase;
    late UpdateStorefront updateStorefrontUseCase;

    setUp(() {
      final fakeStorage = _FakeStorageRepository();
      merchantRepo = _FakeMerchantRepositoryForUpdate();
      uploadLogoUseCase = UploadLogo(fakeStorage);
      uploadBannerUseCase = UploadBanner(fakeStorage);
      updateStorefrontUseCase = UpdateStorefront(
        merchantRepository: merchantRepo,
        uploadLogo: uploadLogoUseCase,
        uploadBanner: uploadBannerUseCase,
      );
    });

    test('W05-D1 UpdateStorefront runs against an update-only fake', () async {
      final result = await updateStorefrontUseCase.call(
        merchantId: 'm1',
        displayName: 'Boulangerie',
      );
      expect(result.isRight, isTrue);
      expect(merchantRepo.updateCalls, 1);
      expect(merchantRepo.lastMerchantId, 'm1');
    });

    test('W05-D1b update failure through the narrow contract is returned',
        () async {
      merchantRepo.shouldFailUpdate = true;
      final result = await updateStorefrontUseCase.call(
        merchantId: 'm1',
        displayName: 'Boulangerie',
      );
      expect(result.isLeft, isTrue);
      expect(result.fold((f) => f.message, (_) => ''), 'Firestore error');
      expect(merchantRepo.updateCalls, 1);
    });

    test('uploads logo then saves logoUrl to Firestore', () async {
      final result = await updateStorefrontUseCase.call(
        merchantId: 'm1',
        logoFilePath: '/tmp/logo.png',
      );

      expect(result.isRight, true);
      expect(merchantRepo.lastMerchantId, 'm1');
      expect(merchantRepo.lastLogoUrl,
          'https://storage.example.com/merchants/m1/logo.png');
      result.fold(
        (_) => fail('Expected success'),
        (merchant) {
          expect(merchant.logoUrl,
              'https://storage.example.com/merchants/m1/logo.png');
        },
      );
    });

    test('updates Firestore without logo when logoFilePath is null', () async {
      final result = await updateStorefrontUseCase.call(
        merchantId: 'm1',
        displayName: 'My Store',
        description: 'A nice store',
      );

      expect(result.isRight, true);
      expect(merchantRepo.lastLogoUrl, isNull);
      expect(merchantRepo.lastMerchantId, 'm1');
    });

    test('returns failure when merchantId is empty', () async {
      final result = await updateStorefrontUseCase.call(
        merchantId: '',
        logoFilePath: '/tmp/logo.png',
      );

      expect(result.isLeft, true);
      expect(merchantRepo.lastMerchantId, isNull);
    });

    test('returns Firestore failure when updateMerchant fails', () async {
      merchantRepo.shouldFailUpdate = true;

      final result = await updateStorefrontUseCase.call(
        merchantId: 'm1',
        logoFilePath: '/tmp/logo.png',
      );

      expect(result.isLeft, true);
      expect(merchantRepo.lastLogoUrl,
          isNotNull); // upload succeeded, Firestore failed
    });
  });
}
