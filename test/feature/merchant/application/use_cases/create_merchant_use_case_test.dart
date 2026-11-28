import 'package:flutter_yuztoo/core/domain/entities/french_commune.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/merchant/application/use_cases/create_merchant_use_case.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/client_gratification_config.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/loyalty_program_config.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/mobility_accessibility.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant_storefront_link.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/merchant_failure.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/repositories/merchant_repository.dart';

class _FakeMerchantRepository implements MerchantRepository {
  bool _merchantExists = false;
  bool _shouldFailCreate = false;
  Merchant? _createdMerchant;

  void setMerchantExists(bool exists) {
    _merchantExists = exists;
  }

  void setShouldFailCreate(bool fail) {
    _shouldFailCreate = fail;
  }

  Merchant? getCreatedMerchant() => _createdMerchant;

  @override
  Future<Result<bool>> merchantExists(String ownerUid) async {
    if (_shouldFailCreate) {
      return const Left<MerchantFailure, bool>(
        MerchantNetworkFailure(),
      );
    }
    return Right<MerchantFailure, bool>(_merchantExists);
  }

  @override
  Future<Result<Merchant>> createMerchantAndLinkUser({
    required Merchant merchant,
    required String userId,
  }) async {
    if (_shouldFailCreate) {
      return const Left<MerchantFailure, Merchant>(
        UnableToCreateMerchantFailure(),
      );
    }
    _createdMerchant = merchant.copyWith(
        id: 'merchant-${DateTime.now().millisecondsSinceEpoch}');
    return Right<MerchantFailure, Merchant>(_createdMerchant!);
  }

  @override
  Future<Result<List<Merchant>>> getMerchantsByOwnerUid(String ownerUid) async {
    final one = await getMerchantByOwnerUid(ownerUid);
    return one.fold<Result<List<Merchant>>>(
      Left.new,
      (m) => Right(m == null ? <Merchant>[] : <Merchant>[m]),
    );
  }

  @override
  Future<Result<Merchant?>> getMerchantByOwnerUid(String ownerUid) async {
    if (_createdMerchant != null && _createdMerchant!.ownerUid == ownerUid) {
      return Right<MerchantFailure, Merchant?>(_createdMerchant);
    }
    return const Right<MerchantFailure, Merchant?>(null);
  }

  @override
  Future<Result<Merchant?>> getMerchantById(String merchantId) async {
    if (_createdMerchant != null && _createdMerchant!.id == merchantId) {
      return Right<MerchantFailure, Merchant?>(_createdMerchant);
    }
    return const Right<MerchantFailure, Merchant?>(null);
  }

  @override
  Future<Result<List<Merchant>>> listMerchants({
    int limit = 20,
    String? cityFilter,
    List<String>? cityFilters,
    int cityFetchCap = 500,
  }) async {
    if (_createdMerchant == null) {
      return const Right<MerchantFailure, List<Merchant>>(<Merchant>[]);
    }
    return Right<MerchantFailure, List<Merchant>>(
        <Merchant>[_createdMerchant!]);
  }

  @override
  Future<Result<List<Merchant>>> getMerchantsByIds(List<String> ids) async {
    if (_createdMerchant == null || !ids.contains(_createdMerchant!.id)) {
      return const Right<MerchantFailure, List<Merchant>>(<Merchant>[]);
    }
    return Right<MerchantFailure, List<Merchant>>(
        <Merchant>[_createdMerchant!]);
  }

  @override
  Future<Result<Unit>> linkExistingMerchantToUser({
    required String merchantId,
    required String userId,
  }) async {
    return const Right<MerchantFailure, Unit>(unit);
  }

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
    if (_createdMerchant == null || _createdMerchant!.id != merchantId) {
      return const Left<MerchantFailure, Merchant>(
        MerchantUnexpectedFailure(message: 'Merchant not found'),
      );
    }
    // Partial update: a null argument means "keep" (as the real
    // repository does), so keep it explicitly — Freezed's copyWith clears.
    _createdMerchant = _createdMerchant!.copyWith(
      displayName: displayName ?? _createdMerchant!.displayName,
      description: description ?? _createdMerchant!.description,
      categories: categories ?? _createdMerchant!.categories,
      logoUrl: logoUrl ?? _createdMerchant!.logoUrl,
      phone: phone ?? _createdMerchant!.phone,
      address: address ?? _createdMerchant!.address,
      websiteUrl: websiteUrl ?? _createdMerchant!.websiteUrl,
      bannerUrl: bannerUrl ?? _createdMerchant!.bannerUrl,
      newsImageUrls: newsImageUrls ?? _createdMerchant!.newsImageUrls,
      status: status ?? _createdMerchant!.status,
      hours: hours ?? _createdMerchant!.hours,
      rappelsAutoClientValidation: rappelsAutoClientValidation ?? _createdMerchant!.rappelsAutoClientValidation,
      rappelsAutoPassageValidation: rappelsAutoPassageValidation ?? _createdMerchant!.rappelsAutoPassageValidation,
      loyaltyProgram: loyaltyProgram ?? _createdMerchant!.loyaltyProgram,
      loyaltyEnabled:
          loyaltyProgram?.programEnabled ?? _createdMerchant!.loyaltyEnabled,
    );
    return Right<MerchantFailure, Merchant>(_createdMerchant!);
  }

  @override
  Future<Result<void>> updateGratificationConfig({
    required String merchantId,
    required ClientGratificationConfig config,
  }) async =>
      const Right<MerchantFailure, void>(null);
}

void main() {
  group('CreateMerchantUseCase', () {
    late _FakeMerchantRepository repository;
    late CreateMerchantUseCase useCase;

    setUp(() {
      repository = _FakeMerchantRepository();
      useCase = CreateMerchantUseCase(repository);
    });

    test('should create merchant successfully when all fields are valid',
        () async {
      repository.setMerchantExists(false);

      final result = await useCase.call(
        ownerUid: 'user-123',
        name: 'Test Business',
        email: 'test@example.com',
        phone: '+33612345678',
        city: 'Paris',
      );

      expect(result.isRight, isTrue);
      final merchant = result.rightOrNull;
      expect(merchant, isNotNull);
      expect(merchant!.name, 'Test Business');
      expect(merchant.email, 'test@example.com');
      expect(merchant.phone, '+33612345678');
      expect(merchant.city, 'Paris');
      expect(merchant.status, 'inactive');
    });

    test('should create merchant with optional fields', () async {
      repository.setMerchantExists(false);

      final result = await useCase.call(
        ownerUid: 'user-123',
        name: 'Test Business',
        email: 'test@example.com',
        phone: '+33612345678',
        city: 'Paris',
        address: '123 Test Street',
        categories: ['Restaurant', 'Food'],
        description: 'A test business',
        hours: {
          'monday': {'open': '09:00', 'close': '18:00'}
        },
      );

      expect(result.isRight, isTrue);
      final merchant = result.rightOrNull;
      expect(merchant, isNotNull);
      expect(merchant!.address, '123 Test Street');
      expect(merchant.categories, ['Restaurant', 'Food']);
      expect(merchant.description, 'A test business');
      expect(merchant.hours, isNotNull);
    });

    test('should return error when ownerUid is empty', () async {
      final result = await useCase.call(
        ownerUid: '',
        name: 'Test Business',
        email: 'test@example.com',
        phone: '+33612345678',
        city: 'Paris',
      );

      expect(result.isLeft, isTrue);
      final failure = result.leftOrNull;
      expect(failure, isA<MerchantUnexpectedFailure>());
      expect(failure?.message, contains('identifiant du propriétaire'));
    });

    test('should return error when name is empty', () async {
      final result = await useCase.call(
        ownerUid: 'user-123',
        name: '',
        email: 'test@example.com',
        phone: '+33612345678',
        city: 'Paris',
      );

      expect(result.isLeft, isTrue);
      final failure = result.leftOrNull;
      expect(failure, isA<MerchantUnexpectedFailure>());
      expect(failure?.message, contains('nom du commerce'));
    });

    test('should return error when email is empty', () async {
      final result = await useCase.call(
        ownerUid: 'user-123',
        name: 'Test Business',
        email: '',
        phone: '+33612345678',
        city: 'Paris',
      );

      expect(result.isLeft, isTrue);
      final failure = result.leftOrNull;
      expect(failure, isA<MerchantUnexpectedFailure>());
      expect(failure?.message, contains('e-mail'));
    });

    test('should return error when phone is empty', () async {
      final result = await useCase.call(
        ownerUid: 'user-123',
        name: 'Test Business',
        email: 'test@example.com',
        phone: '',
        city: 'Paris',
      );

      expect(result.isLeft, isTrue);
      final failure = result.leftOrNull;
      expect(failure, isA<MerchantUnexpectedFailure>());
      expect(failure?.message, contains('téléphone'));
    });

    test('should return error when city is empty', () async {
      final result = await useCase.call(
        ownerUid: 'user-123',
        name: 'Test Business',
        email: 'test@example.com',
        phone: '+33612345678',
        city: '',
      );

      expect(result.isLeft, isTrue);
      final failure = result.leftOrNull;
      expect(failure, isA<MerchantUnexpectedFailure>());
      expect(failure?.message, contains('ville'));
    });

    test('should return error when merchant already exists', () async {
      repository.setMerchantExists(true);

      final result = await useCase.call(
        ownerUid: 'user-123',
        name: 'Test Business',
        email: 'test@example.com',
        phone: '+33612345678',
        city: 'Paris',
      );

      expect(result.isLeft, isTrue);
      final failure = result.leftOrNull;
      expect(failure, isA<MerchantAlreadyExistsFailure>());
    });

    test('should return error when repository fails to check existence',
        () async {
      repository.setMerchantExists(false);
      repository.setShouldFailCreate(true);

      final result = await useCase.call(
        ownerUid: 'user-123',
        name: 'Test Business',
        email: 'test@example.com',
        phone: '+33612345678',
        city: 'Paris',
      );

      expect(result.isLeft, isTrue);
      final failure = result.leftOrNull;
      expect(failure, isA<MerchantNetworkFailure>());
    });

    test('should return error when repository fails to create merchant',
        () async {
      final useCaseWithFailingCreate = CreateMerchantUseCase(
        _FailingCreateRepository(),
      );

      final result = await useCaseWithFailingCreate.call(
        ownerUid: 'user-123',
        name: 'Test Business',
        email: 'test@example.com',
        phone: '+33612345678',
        city: 'Paris',
      );

      expect(result.isLeft, isTrue);
      final failure = result.leftOrNull;
      expect(failure, isA<UnableToCreateMerchantFailure>());
    });
  });
}

class _FailingCreateRepository implements MerchantRepository {
  @override
  Future<Result<bool>> merchantExists(String ownerUid) async {
    return const Right<MerchantFailure, bool>(false);
  }

  @override
  Future<Result<Merchant>> createMerchantAndLinkUser({
    required Merchant merchant,
    required String userId,
  }) async {
    return const Left<MerchantFailure, Merchant>(
      UnableToCreateMerchantFailure(),
    );
  }

  @override
  Future<Result<List<Merchant>>> getMerchantsByOwnerUid(String ownerUid) async {
    final one = await getMerchantByOwnerUid(ownerUid);
    return one.fold<Result<List<Merchant>>>(
      Left.new,
      (m) => Right(m == null ? <Merchant>[] : <Merchant>[m]),
    );
  }

  @override
  Future<Result<Merchant?>> getMerchantByOwnerUid(String ownerUid) async {
    return const Right<MerchantFailure, Merchant?>(null);
  }

  @override
  Future<Result<Merchant?>> getMerchantById(String merchantId) async {
    return const Right<MerchantFailure, Merchant?>(null);
  }

  @override
  Future<Result<List<Merchant>>> listMerchants({
    int limit = 20,
    String? cityFilter,
    List<String>? cityFilters,
    int cityFetchCap = 500,
  }) async {
    return const Right<MerchantFailure, List<Merchant>>(<Merchant>[]);
  }

  @override
  Future<Result<List<Merchant>>> getMerchantsByIds(List<String> ids) async {
    return const Right<MerchantFailure, List<Merchant>>(<Merchant>[]);
  }

  @override
  Future<Result<Unit>> linkExistingMerchantToUser({
    required String merchantId,
    required String userId,
  }) async {
    return const Left<MerchantFailure, Unit>(
      UnableToCreateMerchantFailure(),
    );
  }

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
    return const Left<MerchantFailure, Merchant>(
      UnableToCreateMerchantFailure(),
    );
  }

  @override
  Future<Result<void>> updateGratificationConfig({
    required String merchantId,
    required ClientGratificationConfig config,
  }) async =>
      const Left<MerchantFailure, void>(UnableToCreateMerchantFailure());
}
