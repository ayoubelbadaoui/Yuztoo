// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'merchant.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$Merchant {
  /// Unique identifier for the merchant document
  String get id => throw _privateConstructorUsedError;

  /// User ID of the merchant owner
  String get ownerUid => throw _privateConstructorUsedError;

  /// Business name
  String get name => throw _privateConstructorUsedError;

  /// Business email address
  String get email => throw _privateConstructorUsedError;

  /// Business phone number
  String get phone => throw _privateConstructorUsedError;

  /// City where the business is located
  String get city => throw _privateConstructorUsedError;

  /// Optional official commune metadata. [city] remains for legacy readers.
  FrenchCommune? get commune => throw _privateConstructorUsedError;

  /// Business address (optional)
  String? get address => throw _privateConstructorUsedError;

  /// List of business categories (optional)
  List<String>? get categories => throw _privateConstructorUsedError;

  /// Business description (optional)
  String? get description => throw _privateConstructorUsedError;

  /// Business hours (optional, typically a map or structured data)
  Map<String, dynamic>? get hours => throw _privateConstructorUsedError;

  /// Merchant visibility: `active` = en ligne, `inactive` = hors ligne (défaut)
  String get status => throw _privateConstructorUsedError;

  /// Timestamp when the merchant was created
  DateTime? get createdAt => throw _privateConstructorUsedError;

  /// Timestamp when the merchant was last updated
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Display name for storefront (optional, defaults to name if not set)
  String? get displayName => throw _privateConstructorUsedError;

  /// Logo URL from Firebase Storage (optional)
  String? get logoUrl => throw _privateConstructorUsedError;

  /// Website URL (optional)
  String? get websiteUrl => throw _privateConstructorUsedError;

  /// Enseigne this store belongs to (`organizations/{id}`); null for an
  /// independent shop.
  String? get organizationId => throw _privateConstructorUsedError;

  /// Short name distinguishing stores of one enseigne (e.g. "Belfort Centre").
  String? get storeLabel => throw _privateConstructorUsedError;

  /// Banner image URL from Firebase Storage (optional)
  String? get bannerUrl => throw _privateConstructorUsedError;

  /// Actualite image URLs for storefront slider (optional)
  List<String>? get newsImageUrls => throw _privateConstructorUsedError;

  /// Loyalty program toggle (required by merchant data model).
  bool get loyaltyEnabled => throw _privateConstructorUsedError;

  /// Detailed loyalty settings when present on the merchant document.
  LoyaltyProgramConfig? get loyaltyProgram =>
      throw _privateConstructorUsedError;

  /// Service toggle: messaging / conciergerie (default true).
  bool get messagingEnabled => throw _privateConstructorUsedError;

  /// Service toggle: automatic notifications (default true).
  bool get notificationsAutoEnabled => throw _privateConstructorUsedError;

  /// Service toggle: photo gallery visible on storefront (default true).
  bool get galerieEnabled => throw _privateConstructorUsedError;

  /// Rappels: auto-validate new clients (default true)
  bool? get rappelsAutoClientValidation => throw _privateConstructorUsedError;

  /// Rappels: auto-validate passage (default true)
  bool? get rappelsAutoPassageValidation => throw _privateConstructorUsedError;

  /// When true (default), the same client cannot earn two passages within 1 h.
  bool? get passageCooldownEnabled => throw _privateConstructorUsedError;

  /// Rappels: clients connectés ce mois (agrégat Firestore, défaut 0)
  int get rappelsMonthlyConnectedClients => throw _privateConstructorUsedError;

  /// Rappels: passages validés ce mois (agrégat Firestore, défaut 0)
  int get rappelsMonthlyValidatedPassages => throw _privateConstructorUsedError;

  /// Number of manual notifications sent this week.
  int get weeklyNotifSentCount => throw _privateConstructorUsedError;

  /// When the weekly counter was last reset. Null = never sent.
  DateTime? get weeklyNotifResetAt => throw _privateConstructorUsedError;

  /// Merchant type: 'b2c' (default, sells to consumers) or 'b2b' (service providers).
  String get merchantType => throw _privateConstructorUsedError;

  /// Optional description of a welcome gift for new followers.
  String? get welcomeGiftDescription => throw _privateConstructorUsedError;

  /// Onboarding category ID (e.g. 'food', 'beauty'). Saved at creation.
  String? get categoryId => throw _privateConstructorUsedError;

  /// Onboarding subcategory / precise type (e.g. 'Boulangerie & Pâtisserie').
  String? get subcategoryTitle => throw _privateConstructorUsedError;

  /// Merchant-configured client tier thresholds and visibility settings.
  /// Falls back to [ClientGratificationConfig.defaults] when null.
  ClientGratificationConfig? get gratificationConfig =>
      throw _privateConstructorUsedError;

  /// Server-maintained: Firestore `public_followers_count` (vitrine "Suivi").
  int get publicFollowersCount => throw _privateConstructorUsedError;

  /// Custom vitrine links (reservation, menu, social, etc.).
  List<MerchantStorefrontLink> get storefrontLinks =>
      throw _privateConstructorUsedError;

  /// Billing tier (`subscription_plan` in Firestore). Drives Découvrir visibility.
  MerchantSubscriptionPlan get subscriptionPlan =>
      throw _privateConstructorUsedError;

  /// Declared PMR / wheelchair accessibility of the premises.
  MobilityAccessibility get mobilityAccessibility =>
      throw _privateConstructorUsedError;

  /// Create a copy of Merchant
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MerchantCopyWith<Merchant> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MerchantCopyWith<$Res> {
  factory $MerchantCopyWith(Merchant value, $Res Function(Merchant) then) =
      _$MerchantCopyWithImpl<$Res, Merchant>;
  @useResult
  $Res call(
      {String id,
      String ownerUid,
      String name,
      String email,
      String phone,
      String city,
      FrenchCommune? commune,
      String? address,
      List<String>? categories,
      String? description,
      Map<String, dynamic>? hours,
      String status,
      DateTime? createdAt,
      DateTime? updatedAt,
      String? displayName,
      String? logoUrl,
      String? websiteUrl,
      String? organizationId,
      String? storeLabel,
      String? bannerUrl,
      List<String>? newsImageUrls,
      bool loyaltyEnabled,
      LoyaltyProgramConfig? loyaltyProgram,
      bool messagingEnabled,
      bool notificationsAutoEnabled,
      bool galerieEnabled,
      bool? rappelsAutoClientValidation,
      bool? rappelsAutoPassageValidation,
      bool? passageCooldownEnabled,
      int rappelsMonthlyConnectedClients,
      int rappelsMonthlyValidatedPassages,
      int weeklyNotifSentCount,
      DateTime? weeklyNotifResetAt,
      String merchantType,
      String? welcomeGiftDescription,
      String? categoryId,
      String? subcategoryTitle,
      ClientGratificationConfig? gratificationConfig,
      int publicFollowersCount,
      List<MerchantStorefrontLink> storefrontLinks,
      MerchantSubscriptionPlan subscriptionPlan,
      MobilityAccessibility mobilityAccessibility});
}

/// @nodoc
class _$MerchantCopyWithImpl<$Res, $Val extends Merchant>
    implements $MerchantCopyWith<$Res> {
  _$MerchantCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Merchant
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? ownerUid = null,
    Object? name = null,
    Object? email = null,
    Object? phone = null,
    Object? city = null,
    Object? commune = freezed,
    Object? address = freezed,
    Object? categories = freezed,
    Object? description = freezed,
    Object? hours = freezed,
    Object? status = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? displayName = freezed,
    Object? logoUrl = freezed,
    Object? websiteUrl = freezed,
    Object? organizationId = freezed,
    Object? storeLabel = freezed,
    Object? bannerUrl = freezed,
    Object? newsImageUrls = freezed,
    Object? loyaltyEnabled = null,
    Object? loyaltyProgram = freezed,
    Object? messagingEnabled = null,
    Object? notificationsAutoEnabled = null,
    Object? galerieEnabled = null,
    Object? rappelsAutoClientValidation = freezed,
    Object? rappelsAutoPassageValidation = freezed,
    Object? passageCooldownEnabled = freezed,
    Object? rappelsMonthlyConnectedClients = null,
    Object? rappelsMonthlyValidatedPassages = null,
    Object? weeklyNotifSentCount = null,
    Object? weeklyNotifResetAt = freezed,
    Object? merchantType = null,
    Object? welcomeGiftDescription = freezed,
    Object? categoryId = freezed,
    Object? subcategoryTitle = freezed,
    Object? gratificationConfig = freezed,
    Object? publicFollowersCount = null,
    Object? storefrontLinks = null,
    Object? subscriptionPlan = null,
    Object? mobilityAccessibility = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      ownerUid: null == ownerUid
          ? _value.ownerUid
          : ownerUid // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      email: null == email
          ? _value.email
          : email // ignore: cast_nullable_to_non_nullable
              as String,
      phone: null == phone
          ? _value.phone
          : phone // ignore: cast_nullable_to_non_nullable
              as String,
      city: null == city
          ? _value.city
          : city // ignore: cast_nullable_to_non_nullable
              as String,
      commune: freezed == commune
          ? _value.commune
          : commune // ignore: cast_nullable_to_non_nullable
              as FrenchCommune?,
      address: freezed == address
          ? _value.address
          : address // ignore: cast_nullable_to_non_nullable
              as String?,
      categories: freezed == categories
          ? _value.categories
          : categories // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      hours: freezed == hours
          ? _value.hours
          : hours // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
      status: null == status
          ? _value.status
          : status // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      displayName: freezed == displayName
          ? _value.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String?,
      logoUrl: freezed == logoUrl
          ? _value.logoUrl
          : logoUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      websiteUrl: freezed == websiteUrl
          ? _value.websiteUrl
          : websiteUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      organizationId: freezed == organizationId
          ? _value.organizationId
          : organizationId // ignore: cast_nullable_to_non_nullable
              as String?,
      storeLabel: freezed == storeLabel
          ? _value.storeLabel
          : storeLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      bannerUrl: freezed == bannerUrl
          ? _value.bannerUrl
          : bannerUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      newsImageUrls: freezed == newsImageUrls
          ? _value.newsImageUrls
          : newsImageUrls // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      loyaltyEnabled: null == loyaltyEnabled
          ? _value.loyaltyEnabled
          : loyaltyEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      loyaltyProgram: freezed == loyaltyProgram
          ? _value.loyaltyProgram
          : loyaltyProgram // ignore: cast_nullable_to_non_nullable
              as LoyaltyProgramConfig?,
      messagingEnabled: null == messagingEnabled
          ? _value.messagingEnabled
          : messagingEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      notificationsAutoEnabled: null == notificationsAutoEnabled
          ? _value.notificationsAutoEnabled
          : notificationsAutoEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      galerieEnabled: null == galerieEnabled
          ? _value.galerieEnabled
          : galerieEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      rappelsAutoClientValidation: freezed == rappelsAutoClientValidation
          ? _value.rappelsAutoClientValidation
          : rappelsAutoClientValidation // ignore: cast_nullable_to_non_nullable
              as bool?,
      rappelsAutoPassageValidation: freezed == rappelsAutoPassageValidation
          ? _value.rappelsAutoPassageValidation
          : rappelsAutoPassageValidation // ignore: cast_nullable_to_non_nullable
              as bool?,
      passageCooldownEnabled: freezed == passageCooldownEnabled
          ? _value.passageCooldownEnabled
          : passageCooldownEnabled // ignore: cast_nullable_to_non_nullable
              as bool?,
      rappelsMonthlyConnectedClients: null == rappelsMonthlyConnectedClients
          ? _value.rappelsMonthlyConnectedClients
          : rappelsMonthlyConnectedClients // ignore: cast_nullable_to_non_nullable
              as int,
      rappelsMonthlyValidatedPassages: null == rappelsMonthlyValidatedPassages
          ? _value.rappelsMonthlyValidatedPassages
          : rappelsMonthlyValidatedPassages // ignore: cast_nullable_to_non_nullable
              as int,
      weeklyNotifSentCount: null == weeklyNotifSentCount
          ? _value.weeklyNotifSentCount
          : weeklyNotifSentCount // ignore: cast_nullable_to_non_nullable
              as int,
      weeklyNotifResetAt: freezed == weeklyNotifResetAt
          ? _value.weeklyNotifResetAt
          : weeklyNotifResetAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      merchantType: null == merchantType
          ? _value.merchantType
          : merchantType // ignore: cast_nullable_to_non_nullable
              as String,
      welcomeGiftDescription: freezed == welcomeGiftDescription
          ? _value.welcomeGiftDescription
          : welcomeGiftDescription // ignore: cast_nullable_to_non_nullable
              as String?,
      categoryId: freezed == categoryId
          ? _value.categoryId
          : categoryId // ignore: cast_nullable_to_non_nullable
              as String?,
      subcategoryTitle: freezed == subcategoryTitle
          ? _value.subcategoryTitle
          : subcategoryTitle // ignore: cast_nullable_to_non_nullable
              as String?,
      gratificationConfig: freezed == gratificationConfig
          ? _value.gratificationConfig
          : gratificationConfig // ignore: cast_nullable_to_non_nullable
              as ClientGratificationConfig?,
      publicFollowersCount: null == publicFollowersCount
          ? _value.publicFollowersCount
          : publicFollowersCount // ignore: cast_nullable_to_non_nullable
              as int,
      storefrontLinks: null == storefrontLinks
          ? _value.storefrontLinks
          : storefrontLinks // ignore: cast_nullable_to_non_nullable
              as List<MerchantStorefrontLink>,
      subscriptionPlan: null == subscriptionPlan
          ? _value.subscriptionPlan
          : subscriptionPlan // ignore: cast_nullable_to_non_nullable
              as MerchantSubscriptionPlan,
      mobilityAccessibility: null == mobilityAccessibility
          ? _value.mobilityAccessibility
          : mobilityAccessibility // ignore: cast_nullable_to_non_nullable
              as MobilityAccessibility,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MerchantImplCopyWith<$Res>
    implements $MerchantCopyWith<$Res> {
  factory _$$MerchantImplCopyWith(
          _$MerchantImpl value, $Res Function(_$MerchantImpl) then) =
      __$$MerchantImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String ownerUid,
      String name,
      String email,
      String phone,
      String city,
      FrenchCommune? commune,
      String? address,
      List<String>? categories,
      String? description,
      Map<String, dynamic>? hours,
      String status,
      DateTime? createdAt,
      DateTime? updatedAt,
      String? displayName,
      String? logoUrl,
      String? websiteUrl,
      String? organizationId,
      String? storeLabel,
      String? bannerUrl,
      List<String>? newsImageUrls,
      bool loyaltyEnabled,
      LoyaltyProgramConfig? loyaltyProgram,
      bool messagingEnabled,
      bool notificationsAutoEnabled,
      bool galerieEnabled,
      bool? rappelsAutoClientValidation,
      bool? rappelsAutoPassageValidation,
      bool? passageCooldownEnabled,
      int rappelsMonthlyConnectedClients,
      int rappelsMonthlyValidatedPassages,
      int weeklyNotifSentCount,
      DateTime? weeklyNotifResetAt,
      String merchantType,
      String? welcomeGiftDescription,
      String? categoryId,
      String? subcategoryTitle,
      ClientGratificationConfig? gratificationConfig,
      int publicFollowersCount,
      List<MerchantStorefrontLink> storefrontLinks,
      MerchantSubscriptionPlan subscriptionPlan,
      MobilityAccessibility mobilityAccessibility});
}

/// @nodoc
class __$$MerchantImplCopyWithImpl<$Res>
    extends _$MerchantCopyWithImpl<$Res, _$MerchantImpl>
    implements _$$MerchantImplCopyWith<$Res> {
  __$$MerchantImplCopyWithImpl(
      _$MerchantImpl _value, $Res Function(_$MerchantImpl) _then)
      : super(_value, _then);

  /// Create a copy of Merchant
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? ownerUid = null,
    Object? name = null,
    Object? email = null,
    Object? phone = null,
    Object? city = null,
    Object? commune = freezed,
    Object? address = freezed,
    Object? categories = freezed,
    Object? description = freezed,
    Object? hours = freezed,
    Object? status = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? displayName = freezed,
    Object? logoUrl = freezed,
    Object? websiteUrl = freezed,
    Object? organizationId = freezed,
    Object? storeLabel = freezed,
    Object? bannerUrl = freezed,
    Object? newsImageUrls = freezed,
    Object? loyaltyEnabled = null,
    Object? loyaltyProgram = freezed,
    Object? messagingEnabled = null,
    Object? notificationsAutoEnabled = null,
    Object? galerieEnabled = null,
    Object? rappelsAutoClientValidation = freezed,
    Object? rappelsAutoPassageValidation = freezed,
    Object? passageCooldownEnabled = freezed,
    Object? rappelsMonthlyConnectedClients = null,
    Object? rappelsMonthlyValidatedPassages = null,
    Object? weeklyNotifSentCount = null,
    Object? weeklyNotifResetAt = freezed,
    Object? merchantType = null,
    Object? welcomeGiftDescription = freezed,
    Object? categoryId = freezed,
    Object? subcategoryTitle = freezed,
    Object? gratificationConfig = freezed,
    Object? publicFollowersCount = null,
    Object? storefrontLinks = null,
    Object? subscriptionPlan = null,
    Object? mobilityAccessibility = null,
  }) {
    return _then(_$MerchantImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      ownerUid: null == ownerUid
          ? _value.ownerUid
          : ownerUid // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      email: null == email
          ? _value.email
          : email // ignore: cast_nullable_to_non_nullable
              as String,
      phone: null == phone
          ? _value.phone
          : phone // ignore: cast_nullable_to_non_nullable
              as String,
      city: null == city
          ? _value.city
          : city // ignore: cast_nullable_to_non_nullable
              as String,
      commune: freezed == commune
          ? _value.commune
          : commune // ignore: cast_nullable_to_non_nullable
              as FrenchCommune?,
      address: freezed == address
          ? _value.address
          : address // ignore: cast_nullable_to_non_nullable
              as String?,
      categories: freezed == categories
          ? _value.categories
          : categories // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      hours: freezed == hours
          ? _value.hours
          : hours // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
      status: null == status
          ? _value.status
          : status // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      displayName: freezed == displayName
          ? _value.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String?,
      logoUrl: freezed == logoUrl
          ? _value.logoUrl
          : logoUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      websiteUrl: freezed == websiteUrl
          ? _value.websiteUrl
          : websiteUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      organizationId: freezed == organizationId
          ? _value.organizationId
          : organizationId // ignore: cast_nullable_to_non_nullable
              as String?,
      storeLabel: freezed == storeLabel
          ? _value.storeLabel
          : storeLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      bannerUrl: freezed == bannerUrl
          ? _value.bannerUrl
          : bannerUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      newsImageUrls: freezed == newsImageUrls
          ? _value.newsImageUrls
          : newsImageUrls // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      loyaltyEnabled: null == loyaltyEnabled
          ? _value.loyaltyEnabled
          : loyaltyEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      loyaltyProgram: freezed == loyaltyProgram
          ? _value.loyaltyProgram
          : loyaltyProgram // ignore: cast_nullable_to_non_nullable
              as LoyaltyProgramConfig?,
      messagingEnabled: null == messagingEnabled
          ? _value.messagingEnabled
          : messagingEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      notificationsAutoEnabled: null == notificationsAutoEnabled
          ? _value.notificationsAutoEnabled
          : notificationsAutoEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      galerieEnabled: null == galerieEnabled
          ? _value.galerieEnabled
          : galerieEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      rappelsAutoClientValidation: freezed == rappelsAutoClientValidation
          ? _value.rappelsAutoClientValidation
          : rappelsAutoClientValidation // ignore: cast_nullable_to_non_nullable
              as bool?,
      rappelsAutoPassageValidation: freezed == rappelsAutoPassageValidation
          ? _value.rappelsAutoPassageValidation
          : rappelsAutoPassageValidation // ignore: cast_nullable_to_non_nullable
              as bool?,
      passageCooldownEnabled: freezed == passageCooldownEnabled
          ? _value.passageCooldownEnabled
          : passageCooldownEnabled // ignore: cast_nullable_to_non_nullable
              as bool?,
      rappelsMonthlyConnectedClients: null == rappelsMonthlyConnectedClients
          ? _value.rappelsMonthlyConnectedClients
          : rappelsMonthlyConnectedClients // ignore: cast_nullable_to_non_nullable
              as int,
      rappelsMonthlyValidatedPassages: null == rappelsMonthlyValidatedPassages
          ? _value.rappelsMonthlyValidatedPassages
          : rappelsMonthlyValidatedPassages // ignore: cast_nullable_to_non_nullable
              as int,
      weeklyNotifSentCount: null == weeklyNotifSentCount
          ? _value.weeklyNotifSentCount
          : weeklyNotifSentCount // ignore: cast_nullable_to_non_nullable
              as int,
      weeklyNotifResetAt: freezed == weeklyNotifResetAt
          ? _value.weeklyNotifResetAt
          : weeklyNotifResetAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      merchantType: null == merchantType
          ? _value.merchantType
          : merchantType // ignore: cast_nullable_to_non_nullable
              as String,
      welcomeGiftDescription: freezed == welcomeGiftDescription
          ? _value.welcomeGiftDescription
          : welcomeGiftDescription // ignore: cast_nullable_to_non_nullable
              as String?,
      categoryId: freezed == categoryId
          ? _value.categoryId
          : categoryId // ignore: cast_nullable_to_non_nullable
              as String?,
      subcategoryTitle: freezed == subcategoryTitle
          ? _value.subcategoryTitle
          : subcategoryTitle // ignore: cast_nullable_to_non_nullable
              as String?,
      gratificationConfig: freezed == gratificationConfig
          ? _value.gratificationConfig
          : gratificationConfig // ignore: cast_nullable_to_non_nullable
              as ClientGratificationConfig?,
      publicFollowersCount: null == publicFollowersCount
          ? _value.publicFollowersCount
          : publicFollowersCount // ignore: cast_nullable_to_non_nullable
              as int,
      storefrontLinks: null == storefrontLinks
          ? _value.storefrontLinks
          : storefrontLinks // ignore: cast_nullable_to_non_nullable
              as List<MerchantStorefrontLink>,
      subscriptionPlan: null == subscriptionPlan
          ? _value.subscriptionPlan
          : subscriptionPlan // ignore: cast_nullable_to_non_nullable
              as MerchantSubscriptionPlan,
      mobilityAccessibility: null == mobilityAccessibility
          ? _value.mobilityAccessibility
          : mobilityAccessibility // ignore: cast_nullable_to_non_nullable
              as MobilityAccessibility,
    ));
  }
}

/// @nodoc

class _$MerchantImpl extends _Merchant {
  const _$MerchantImpl(
      {required this.id,
      required this.ownerUid,
      required this.name,
      required this.email,
      required this.phone,
      required this.city,
      this.commune,
      this.address,
      this.categories,
      this.description,
      this.hours,
      this.status = 'inactive',
      this.createdAt,
      this.updatedAt,
      this.displayName,
      this.logoUrl,
      this.websiteUrl,
      this.organizationId,
      this.storeLabel,
      this.bannerUrl,
      this.newsImageUrls,
      this.loyaltyEnabled = false,
      this.loyaltyProgram,
      this.messagingEnabled = true,
      this.notificationsAutoEnabled = true,
      this.galerieEnabled = true,
      this.rappelsAutoClientValidation,
      this.rappelsAutoPassageValidation,
      this.passageCooldownEnabled,
      this.rappelsMonthlyConnectedClients = 0,
      this.rappelsMonthlyValidatedPassages = 0,
      this.weeklyNotifSentCount = 0,
      this.weeklyNotifResetAt,
      this.merchantType = 'b2c',
      this.welcomeGiftDescription,
      this.categoryId,
      this.subcategoryTitle,
      this.gratificationConfig,
      this.publicFollowersCount = 0,
      this.storefrontLinks = const <MerchantStorefrontLink>[],
      this.subscriptionPlan = MerchantSubscriptionPlan.gratuit,
      this.mobilityAccessibility = MobilityAccessibility.defaultValue})
      : super._();

  /// Unique identifier for the merchant document
  @override
  final String id;

  /// User ID of the merchant owner
  @override
  final String ownerUid;

  /// Business name
  @override
  final String name;

  /// Business email address
  @override
  final String email;

  /// Business phone number
  @override
  final String phone;

  /// City where the business is located
  @override
  final String city;

  /// Optional official commune metadata. [city] remains for legacy readers.
  @override
  final FrenchCommune? commune;

  /// Business address (optional)
  @override
  final String? address;

  /// List of business categories (optional)
  @override
  final List<String>? categories;

  /// Business description (optional)
  @override
  final String? description;

  /// Business hours (optional, typically a map or structured data)
  @override
  final Map<String, dynamic>? hours;

  /// Merchant visibility: `active` = en ligne, `inactive` = hors ligne (défaut)
  @override
  @JsonKey()
  final String status;

  /// Timestamp when the merchant was created
  @override
  final DateTime? createdAt;

  /// Timestamp when the merchant was last updated
  @override
  final DateTime? updatedAt;

  /// Display name for storefront (optional, defaults to name if not set)
  @override
  final String? displayName;

  /// Logo URL from Firebase Storage (optional)
  @override
  final String? logoUrl;

  /// Website URL (optional)
  @override
  final String? websiteUrl;

  /// Enseigne this store belongs to (`organizations/{id}`); null for an
  /// independent shop.
  @override
  final String? organizationId;

  /// Short name distinguishing stores of one enseigne (e.g. "Belfort Centre").
  @override
  final String? storeLabel;

  /// Banner image URL from Firebase Storage (optional)
  @override
  final String? bannerUrl;

  /// Actualite image URLs for storefront slider (optional)
  @override
  final List<String>? newsImageUrls;

  /// Loyalty program toggle (required by merchant data model).
  @override
  @JsonKey()
  final bool loyaltyEnabled;

  /// Detailed loyalty settings when present on the merchant document.
  @override
  final LoyaltyProgramConfig? loyaltyProgram;

  /// Service toggle: messaging / conciergerie (default true).
  @override
  @JsonKey()
  final bool messagingEnabled;

  /// Service toggle: automatic notifications (default true).
  @override
  @JsonKey()
  final bool notificationsAutoEnabled;

  /// Service toggle: photo gallery visible on storefront (default true).
  @override
  @JsonKey()
  final bool galerieEnabled;

  /// Rappels: auto-validate new clients (default true)
  @override
  final bool? rappelsAutoClientValidation;

  /// Rappels: auto-validate passage (default true)
  @override
  final bool? rappelsAutoPassageValidation;

  /// When true (default), the same client cannot earn two passages within 1 h.
  @override
  final bool? passageCooldownEnabled;

  /// Rappels: clients connectés ce mois (agrégat Firestore, défaut 0)
  @override
  @JsonKey()
  final int rappelsMonthlyConnectedClients;

  /// Rappels: passages validés ce mois (agrégat Firestore, défaut 0)
  @override
  @JsonKey()
  final int rappelsMonthlyValidatedPassages;

  /// Number of manual notifications sent this week.
  @override
  @JsonKey()
  final int weeklyNotifSentCount;

  /// When the weekly counter was last reset. Null = never sent.
  @override
  final DateTime? weeklyNotifResetAt;

  /// Merchant type: 'b2c' (default, sells to consumers) or 'b2b' (service providers).
  @override
  @JsonKey()
  final String merchantType;

  /// Optional description of a welcome gift for new followers.
  @override
  final String? welcomeGiftDescription;

  /// Onboarding category ID (e.g. 'food', 'beauty'). Saved at creation.
  @override
  final String? categoryId;

  /// Onboarding subcategory / precise type (e.g. 'Boulangerie & Pâtisserie').
  @override
  final String? subcategoryTitle;

  /// Merchant-configured client tier thresholds and visibility settings.
  /// Falls back to [ClientGratificationConfig.defaults] when null.
  @override
  final ClientGratificationConfig? gratificationConfig;

  /// Server-maintained: Firestore `public_followers_count` (vitrine "Suivi").
  @override
  @JsonKey()
  final int publicFollowersCount;

  /// Custom vitrine links (reservation, menu, social, etc.).
  @override
  @JsonKey()
  final List<MerchantStorefrontLink> storefrontLinks;

  /// Billing tier (`subscription_plan` in Firestore). Drives Découvrir visibility.
  @override
  @JsonKey()
  final MerchantSubscriptionPlan subscriptionPlan;

  /// Declared PMR / wheelchair accessibility of the premises.
  @override
  @JsonKey()
  final MobilityAccessibility mobilityAccessibility;

  @override
  String toString() {
    return 'Merchant(id: $id, ownerUid: $ownerUid, name: $name, email: $email, phone: $phone, city: $city, commune: $commune, address: $address, categories: $categories, description: $description, hours: $hours, status: $status, createdAt: $createdAt, updatedAt: $updatedAt, displayName: $displayName, logoUrl: $logoUrl, websiteUrl: $websiteUrl, organizationId: $organizationId, storeLabel: $storeLabel, bannerUrl: $bannerUrl, newsImageUrls: $newsImageUrls, loyaltyEnabled: $loyaltyEnabled, loyaltyProgram: $loyaltyProgram, messagingEnabled: $messagingEnabled, notificationsAutoEnabled: $notificationsAutoEnabled, galerieEnabled: $galerieEnabled, rappelsAutoClientValidation: $rappelsAutoClientValidation, rappelsAutoPassageValidation: $rappelsAutoPassageValidation, passageCooldownEnabled: $passageCooldownEnabled, rappelsMonthlyConnectedClients: $rappelsMonthlyConnectedClients, rappelsMonthlyValidatedPassages: $rappelsMonthlyValidatedPassages, weeklyNotifSentCount: $weeklyNotifSentCount, weeklyNotifResetAt: $weeklyNotifResetAt, merchantType: $merchantType, welcomeGiftDescription: $welcomeGiftDescription, categoryId: $categoryId, subcategoryTitle: $subcategoryTitle, gratificationConfig: $gratificationConfig, publicFollowersCount: $publicFollowersCount, storefrontLinks: $storefrontLinks, subscriptionPlan: $subscriptionPlan, mobilityAccessibility: $mobilityAccessibility)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MerchantImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.ownerUid, ownerUid) ||
                other.ownerUid == ownerUid) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.city, city) || other.city == city) &&
            (identical(other.commune, commune) || other.commune == commune) &&
            (identical(other.address, address) || other.address == address) &&
            const DeepCollectionEquality()
                .equals(other.categories, categories) &&
            (identical(other.description, description) ||
                other.description == description) &&
            const DeepCollectionEquality().equals(other.hours, hours) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl) &&
            (identical(other.websiteUrl, websiteUrl) ||
                other.websiteUrl == websiteUrl) &&
            (identical(other.organizationId, organizationId) ||
                other.organizationId == organizationId) &&
            (identical(other.storeLabel, storeLabel) ||
                other.storeLabel == storeLabel) &&
            (identical(other.bannerUrl, bannerUrl) ||
                other.bannerUrl == bannerUrl) &&
            const DeepCollectionEquality()
                .equals(other.newsImageUrls, newsImageUrls) &&
            (identical(other.loyaltyEnabled, loyaltyEnabled) ||
                other.loyaltyEnabled == loyaltyEnabled) &&
            (identical(other.loyaltyProgram, loyaltyProgram) ||
                other.loyaltyProgram == loyaltyProgram) &&
            (identical(other.messagingEnabled, messagingEnabled) ||
                other.messagingEnabled == messagingEnabled) &&
            (identical(other.notificationsAutoEnabled, notificationsAutoEnabled) ||
                other.notificationsAutoEnabled == notificationsAutoEnabled) &&
            (identical(other.galerieEnabled, galerieEnabled) ||
                other.galerieEnabled == galerieEnabled) &&
            (identical(other.rappelsAutoClientValidation, rappelsAutoClientValidation) ||
                other.rappelsAutoClientValidation ==
                    rappelsAutoClientValidation) &&
            (identical(other.rappelsAutoPassageValidation, rappelsAutoPassageValidation) ||
                other.rappelsAutoPassageValidation ==
                    rappelsAutoPassageValidation) &&
            (identical(other.passageCooldownEnabled, passageCooldownEnabled) ||
                other.passageCooldownEnabled == passageCooldownEnabled) &&
            (identical(other.rappelsMonthlyConnectedClients, rappelsMonthlyConnectedClients) ||
                other.rappelsMonthlyConnectedClients ==
                    rappelsMonthlyConnectedClients) &&
            (identical(other.rappelsMonthlyValidatedPassages, rappelsMonthlyValidatedPassages) ||
                other.rappelsMonthlyValidatedPassages ==
                    rappelsMonthlyValidatedPassages) &&
            (identical(other.weeklyNotifSentCount, weeklyNotifSentCount) ||
                other.weeklyNotifSentCount == weeklyNotifSentCount) &&
            (identical(other.weeklyNotifResetAt, weeklyNotifResetAt) ||
                other.weeklyNotifResetAt == weeklyNotifResetAt) &&
            (identical(other.merchantType, merchantType) ||
                other.merchantType == merchantType) &&
            (identical(other.welcomeGiftDescription, welcomeGiftDescription) ||
                other.welcomeGiftDescription == welcomeGiftDescription) &&
            (identical(other.categoryId, categoryId) ||
                other.categoryId == categoryId) &&
            (identical(other.subcategoryTitle, subcategoryTitle) ||
                other.subcategoryTitle == subcategoryTitle) &&
            (identical(other.gratificationConfig, gratificationConfig) ||
                other.gratificationConfig == gratificationConfig) &&
            (identical(other.publicFollowersCount, publicFollowersCount) || other.publicFollowersCount == publicFollowersCount) &&
            const DeepCollectionEquality().equals(other.storefrontLinks, storefrontLinks) &&
            (identical(other.subscriptionPlan, subscriptionPlan) || other.subscriptionPlan == subscriptionPlan) &&
            (identical(other.mobilityAccessibility, mobilityAccessibility) || other.mobilityAccessibility == mobilityAccessibility));
  }

  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        id,
        ownerUid,
        name,
        email,
        phone,
        city,
        commune,
        address,
        const DeepCollectionEquality().hash(categories),
        description,
        const DeepCollectionEquality().hash(hours),
        status,
        createdAt,
        updatedAt,
        displayName,
        logoUrl,
        websiteUrl,
        organizationId,
        storeLabel,
        bannerUrl,
        const DeepCollectionEquality().hash(newsImageUrls),
        loyaltyEnabled,
        loyaltyProgram,
        messagingEnabled,
        notificationsAutoEnabled,
        galerieEnabled,
        rappelsAutoClientValidation,
        rappelsAutoPassageValidation,
        passageCooldownEnabled,
        rappelsMonthlyConnectedClients,
        rappelsMonthlyValidatedPassages,
        weeklyNotifSentCount,
        weeklyNotifResetAt,
        merchantType,
        welcomeGiftDescription,
        categoryId,
        subcategoryTitle,
        gratificationConfig,
        publicFollowersCount,
        const DeepCollectionEquality().hash(storefrontLinks),
        subscriptionPlan,
        mobilityAccessibility
      ]);

  /// Create a copy of Merchant
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MerchantImplCopyWith<_$MerchantImpl> get copyWith =>
      __$$MerchantImplCopyWithImpl<_$MerchantImpl>(this, _$identity);
}

abstract class _Merchant extends Merchant {
  const factory _Merchant(
      {required final String id,
      required final String ownerUid,
      required final String name,
      required final String email,
      required final String phone,
      required final String city,
      final FrenchCommune? commune,
      final String? address,
      final List<String>? categories,
      final String? description,
      final Map<String, dynamic>? hours,
      final String status,
      final DateTime? createdAt,
      final DateTime? updatedAt,
      final String? displayName,
      final String? logoUrl,
      final String? websiteUrl,
      final String? organizationId,
      final String? storeLabel,
      final String? bannerUrl,
      final List<String>? newsImageUrls,
      final bool loyaltyEnabled,
      final LoyaltyProgramConfig? loyaltyProgram,
      final bool messagingEnabled,
      final bool notificationsAutoEnabled,
      final bool galerieEnabled,
      final bool? rappelsAutoClientValidation,
      final bool? rappelsAutoPassageValidation,
      final bool? passageCooldownEnabled,
      final int rappelsMonthlyConnectedClients,
      final int rappelsMonthlyValidatedPassages,
      final int weeklyNotifSentCount,
      final DateTime? weeklyNotifResetAt,
      final String merchantType,
      final String? welcomeGiftDescription,
      final String? categoryId,
      final String? subcategoryTitle,
      final ClientGratificationConfig? gratificationConfig,
      final int publicFollowersCount,
      final List<MerchantStorefrontLink> storefrontLinks,
      final MerchantSubscriptionPlan subscriptionPlan,
      final MobilityAccessibility mobilityAccessibility}) = _$MerchantImpl;
  const _Merchant._() : super._();

  /// Unique identifier for the merchant document
  @override
  String get id;

  /// User ID of the merchant owner
  @override
  String get ownerUid;

  /// Business name
  @override
  String get name;

  /// Business email address
  @override
  String get email;

  /// Business phone number
  @override
  String get phone;

  /// City where the business is located
  @override
  String get city;

  /// Optional official commune metadata. [city] remains for legacy readers.
  @override
  FrenchCommune? get commune;

  /// Business address (optional)
  @override
  String? get address;

  /// List of business categories (optional)
  @override
  List<String>? get categories;

  /// Business description (optional)
  @override
  String? get description;

  /// Business hours (optional, typically a map or structured data)
  @override
  Map<String, dynamic>? get hours;

  /// Merchant visibility: `active` = en ligne, `inactive` = hors ligne (défaut)
  @override
  String get status;

  /// Timestamp when the merchant was created
  @override
  DateTime? get createdAt;

  /// Timestamp when the merchant was last updated
  @override
  DateTime? get updatedAt;

  /// Display name for storefront (optional, defaults to name if not set)
  @override
  String? get displayName;

  /// Logo URL from Firebase Storage (optional)
  @override
  String? get logoUrl;

  /// Website URL (optional)
  @override
  String? get websiteUrl;

  /// Enseigne this store belongs to (`organizations/{id}`); null for an
  /// independent shop.
  @override
  String? get organizationId;

  /// Short name distinguishing stores of one enseigne (e.g. "Belfort Centre").
  @override
  String? get storeLabel;

  /// Banner image URL from Firebase Storage (optional)
  @override
  String? get bannerUrl;

  /// Actualite image URLs for storefront slider (optional)
  @override
  List<String>? get newsImageUrls;

  /// Loyalty program toggle (required by merchant data model).
  @override
  bool get loyaltyEnabled;

  /// Detailed loyalty settings when present on the merchant document.
  @override
  LoyaltyProgramConfig? get loyaltyProgram;

  /// Service toggle: messaging / conciergerie (default true).
  @override
  bool get messagingEnabled;

  /// Service toggle: automatic notifications (default true).
  @override
  bool get notificationsAutoEnabled;

  /// Service toggle: photo gallery visible on storefront (default true).
  @override
  bool get galerieEnabled;

  /// Rappels: auto-validate new clients (default true)
  @override
  bool? get rappelsAutoClientValidation;

  /// Rappels: auto-validate passage (default true)
  @override
  bool? get rappelsAutoPassageValidation;

  /// When true (default), the same client cannot earn two passages within 1 h.
  @override
  bool? get passageCooldownEnabled;

  /// Rappels: clients connectés ce mois (agrégat Firestore, défaut 0)
  @override
  int get rappelsMonthlyConnectedClients;

  /// Rappels: passages validés ce mois (agrégat Firestore, défaut 0)
  @override
  int get rappelsMonthlyValidatedPassages;

  /// Number of manual notifications sent this week.
  @override
  int get weeklyNotifSentCount;

  /// When the weekly counter was last reset. Null = never sent.
  @override
  DateTime? get weeklyNotifResetAt;

  /// Merchant type: 'b2c' (default, sells to consumers) or 'b2b' (service providers).
  @override
  String get merchantType;

  /// Optional description of a welcome gift for new followers.
  @override
  String? get welcomeGiftDescription;

  /// Onboarding category ID (e.g. 'food', 'beauty'). Saved at creation.
  @override
  String? get categoryId;

  /// Onboarding subcategory / precise type (e.g. 'Boulangerie & Pâtisserie').
  @override
  String? get subcategoryTitle;

  /// Merchant-configured client tier thresholds and visibility settings.
  /// Falls back to [ClientGratificationConfig.defaults] when null.
  @override
  ClientGratificationConfig? get gratificationConfig;

  /// Server-maintained: Firestore `public_followers_count` (vitrine "Suivi").
  @override
  int get publicFollowersCount;

  /// Custom vitrine links (reservation, menu, social, etc.).
  @override
  List<MerchantStorefrontLink> get storefrontLinks;

  /// Billing tier (`subscription_plan` in Firestore). Drives Découvrir visibility.
  @override
  MerchantSubscriptionPlan get subscriptionPlan;

  /// Declared PMR / wheelchair accessibility of the premises.
  @override
  MobilityAccessibility get mobilityAccessibility;

  /// Create a copy of Merchant
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MerchantImplCopyWith<_$MerchantImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
