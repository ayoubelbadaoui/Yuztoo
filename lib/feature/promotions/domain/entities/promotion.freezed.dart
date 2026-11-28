// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'promotion.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$Promotion {
  String get id => throw _privateConstructorUsedError;
  String get merchantId => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String get subtitle => throw _privateConstructorUsedError;
  DateTime get dateFrom => throw _privateConstructorUsedError;
  DateTime get dateTo => throw _privateConstructorUsedError;
  ClientType get selectedClientType => throw _privateConstructorUsedError;
  bool get isOnline => throw _privateConstructorUsedError;

  /// Local file path (when picked, before upload). Never persisted.
  String? get imagePath => throw _privateConstructorUsedError;

  /// Storage URL after upload (persisted in Firestore).
  String? get imageUrl => throw _privateConstructorUsedError;

  /// Number of times clients have viewed this promotion.
  int get viewCount => throw _privateConstructorUsedError;

  /// Targeted CRM segments for premium promos (values: 'vip', 'soutien', 'habitue').
  List<String> get targetSegments => throw _privateConstructorUsedError;

  /// Geographic broadcast zone for payant promos.
  PromotionZone? get diffusionZone => throw _privateConstructorUsedError;

  /// Distribution scope: 'mes_clients' | 'yuztoo' | 'ville' | 'quartier' | 'proche'.
  String? get targetScope => throw _privateConstructorUsedError;

  /// Human-readable zone label (e.g. "Paris 11e").
  String? get targetZoneLabel => throw _privateConstructorUsedError;

  /// Estimated number of clients reached (0 = unknown / not computed yet).
  int get estimatedReach => throw _privateConstructorUsedError;

  /// Create a copy of Promotion
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $PromotionCopyWith<Promotion> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $PromotionCopyWith<$Res> {
  factory $PromotionCopyWith(Promotion value, $Res Function(Promotion) then) =
      _$PromotionCopyWithImpl<$Res, Promotion>;
  @useResult
  $Res call(
      {String id,
      String merchantId,
      String title,
      String subtitle,
      DateTime dateFrom,
      DateTime dateTo,
      ClientType selectedClientType,
      bool isOnline,
      String? imagePath,
      String? imageUrl,
      int viewCount,
      List<String> targetSegments,
      PromotionZone? diffusionZone,
      String? targetScope,
      String? targetZoneLabel,
      int estimatedReach});
}

/// @nodoc
class _$PromotionCopyWithImpl<$Res, $Val extends Promotion>
    implements $PromotionCopyWith<$Res> {
  _$PromotionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Promotion
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? merchantId = null,
    Object? title = null,
    Object? subtitle = null,
    Object? dateFrom = null,
    Object? dateTo = null,
    Object? selectedClientType = null,
    Object? isOnline = null,
    Object? imagePath = freezed,
    Object? imageUrl = freezed,
    Object? viewCount = null,
    Object? targetSegments = null,
    Object? diffusionZone = freezed,
    Object? targetScope = freezed,
    Object? targetZoneLabel = freezed,
    Object? estimatedReach = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      merchantId: null == merchantId
          ? _value.merchantId
          : merchantId // ignore: cast_nullable_to_non_nullable
              as String,
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      subtitle: null == subtitle
          ? _value.subtitle
          : subtitle // ignore: cast_nullable_to_non_nullable
              as String,
      dateFrom: null == dateFrom
          ? _value.dateFrom
          : dateFrom // ignore: cast_nullable_to_non_nullable
              as DateTime,
      dateTo: null == dateTo
          ? _value.dateTo
          : dateTo // ignore: cast_nullable_to_non_nullable
              as DateTime,
      selectedClientType: null == selectedClientType
          ? _value.selectedClientType
          : selectedClientType // ignore: cast_nullable_to_non_nullable
              as ClientType,
      isOnline: null == isOnline
          ? _value.isOnline
          : isOnline // ignore: cast_nullable_to_non_nullable
              as bool,
      imagePath: freezed == imagePath
          ? _value.imagePath
          : imagePath // ignore: cast_nullable_to_non_nullable
              as String?,
      imageUrl: freezed == imageUrl
          ? _value.imageUrl
          : imageUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      viewCount: null == viewCount
          ? _value.viewCount
          : viewCount // ignore: cast_nullable_to_non_nullable
              as int,
      targetSegments: null == targetSegments
          ? _value.targetSegments
          : targetSegments // ignore: cast_nullable_to_non_nullable
              as List<String>,
      diffusionZone: freezed == diffusionZone
          ? _value.diffusionZone
          : diffusionZone // ignore: cast_nullable_to_non_nullable
              as PromotionZone?,
      targetScope: freezed == targetScope
          ? _value.targetScope
          : targetScope // ignore: cast_nullable_to_non_nullable
              as String?,
      targetZoneLabel: freezed == targetZoneLabel
          ? _value.targetZoneLabel
          : targetZoneLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      estimatedReach: null == estimatedReach
          ? _value.estimatedReach
          : estimatedReach // ignore: cast_nullable_to_non_nullable
              as int,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$PromotionImplCopyWith<$Res>
    implements $PromotionCopyWith<$Res> {
  factory _$$PromotionImplCopyWith(
          _$PromotionImpl value, $Res Function(_$PromotionImpl) then) =
      __$$PromotionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String merchantId,
      String title,
      String subtitle,
      DateTime dateFrom,
      DateTime dateTo,
      ClientType selectedClientType,
      bool isOnline,
      String? imagePath,
      String? imageUrl,
      int viewCount,
      List<String> targetSegments,
      PromotionZone? diffusionZone,
      String? targetScope,
      String? targetZoneLabel,
      int estimatedReach});
}

/// @nodoc
class __$$PromotionImplCopyWithImpl<$Res>
    extends _$PromotionCopyWithImpl<$Res, _$PromotionImpl>
    implements _$$PromotionImplCopyWith<$Res> {
  __$$PromotionImplCopyWithImpl(
      _$PromotionImpl _value, $Res Function(_$PromotionImpl) _then)
      : super(_value, _then);

  /// Create a copy of Promotion
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? merchantId = null,
    Object? title = null,
    Object? subtitle = null,
    Object? dateFrom = null,
    Object? dateTo = null,
    Object? selectedClientType = null,
    Object? isOnline = null,
    Object? imagePath = freezed,
    Object? imageUrl = freezed,
    Object? viewCount = null,
    Object? targetSegments = null,
    Object? diffusionZone = freezed,
    Object? targetScope = freezed,
    Object? targetZoneLabel = freezed,
    Object? estimatedReach = null,
  }) {
    return _then(_$PromotionImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      merchantId: null == merchantId
          ? _value.merchantId
          : merchantId // ignore: cast_nullable_to_non_nullable
              as String,
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      subtitle: null == subtitle
          ? _value.subtitle
          : subtitle // ignore: cast_nullable_to_non_nullable
              as String,
      dateFrom: null == dateFrom
          ? _value.dateFrom
          : dateFrom // ignore: cast_nullable_to_non_nullable
              as DateTime,
      dateTo: null == dateTo
          ? _value.dateTo
          : dateTo // ignore: cast_nullable_to_non_nullable
              as DateTime,
      selectedClientType: null == selectedClientType
          ? _value.selectedClientType
          : selectedClientType // ignore: cast_nullable_to_non_nullable
              as ClientType,
      isOnline: null == isOnline
          ? _value.isOnline
          : isOnline // ignore: cast_nullable_to_non_nullable
              as bool,
      imagePath: freezed == imagePath
          ? _value.imagePath
          : imagePath // ignore: cast_nullable_to_non_nullable
              as String?,
      imageUrl: freezed == imageUrl
          ? _value.imageUrl
          : imageUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      viewCount: null == viewCount
          ? _value.viewCount
          : viewCount // ignore: cast_nullable_to_non_nullable
              as int,
      targetSegments: null == targetSegments
          ? _value._targetSegments
          : targetSegments // ignore: cast_nullable_to_non_nullable
              as List<String>,
      diffusionZone: freezed == diffusionZone
          ? _value.diffusionZone
          : diffusionZone // ignore: cast_nullable_to_non_nullable
              as PromotionZone?,
      targetScope: freezed == targetScope
          ? _value.targetScope
          : targetScope // ignore: cast_nullable_to_non_nullable
              as String?,
      targetZoneLabel: freezed == targetZoneLabel
          ? _value.targetZoneLabel
          : targetZoneLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      estimatedReach: null == estimatedReach
          ? _value.estimatedReach
          : estimatedReach // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc

class _$PromotionImpl implements _Promotion {
  const _$PromotionImpl(
      {required this.id,
      required this.merchantId,
      required this.title,
      required this.subtitle,
      required this.dateFrom,
      required this.dateTo,
      required this.selectedClientType,
      required this.isOnline,
      this.imagePath,
      this.imageUrl,
      this.viewCount = 0,
      final List<String> targetSegments = const <String>[],
      this.diffusionZone,
      this.targetScope,
      this.targetZoneLabel,
      this.estimatedReach = 0})
      : _targetSegments = targetSegments;

  @override
  final String id;
  @override
  final String merchantId;
  @override
  final String title;
  @override
  final String subtitle;
  @override
  final DateTime dateFrom;
  @override
  final DateTime dateTo;
  @override
  final ClientType selectedClientType;
  @override
  final bool isOnline;

  /// Local file path (when picked, before upload). Never persisted.
  @override
  final String? imagePath;

  /// Storage URL after upload (persisted in Firestore).
  @override
  final String? imageUrl;

  /// Number of times clients have viewed this promotion.
  @override
  @JsonKey()
  final int viewCount;

  /// Targeted CRM segments for premium promos (values: 'vip', 'soutien', 'habitue').
  final List<String> _targetSegments;

  /// Targeted CRM segments for premium promos (values: 'vip', 'soutien', 'habitue').
  @override
  @JsonKey()
  List<String> get targetSegments {
    if (_targetSegments is EqualUnmodifiableListView) return _targetSegments;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_targetSegments);
  }

  /// Geographic broadcast zone for payant promos.
  @override
  final PromotionZone? diffusionZone;

  /// Distribution scope: 'mes_clients' | 'yuztoo' | 'ville' | 'quartier' | 'proche'.
  @override
  final String? targetScope;

  /// Human-readable zone label (e.g. "Paris 11e").
  @override
  final String? targetZoneLabel;

  /// Estimated number of clients reached (0 = unknown / not computed yet).
  @override
  @JsonKey()
  final int estimatedReach;

  @override
  String toString() {
    return 'Promotion._snapshot(id: $id, merchantId: $merchantId, title: $title, subtitle: $subtitle, dateFrom: $dateFrom, dateTo: $dateTo, selectedClientType: $selectedClientType, isOnline: $isOnline, imagePath: $imagePath, imageUrl: $imageUrl, viewCount: $viewCount, targetSegments: $targetSegments, diffusionZone: $diffusionZone, targetScope: $targetScope, targetZoneLabel: $targetZoneLabel, estimatedReach: $estimatedReach)';
  }

  /// Create a copy of Promotion
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$PromotionImplCopyWith<_$PromotionImpl> get copyWith =>
      __$$PromotionImplCopyWithImpl<_$PromotionImpl>(this, _$identity);
}

abstract class _Promotion implements Promotion {
  const factory _Promotion(
      {required final String id,
      required final String merchantId,
      required final String title,
      required final String subtitle,
      required final DateTime dateFrom,
      required final DateTime dateTo,
      required final ClientType selectedClientType,
      required final bool isOnline,
      final String? imagePath,
      final String? imageUrl,
      final int viewCount,
      final List<String> targetSegments,
      final PromotionZone? diffusionZone,
      final String? targetScope,
      final String? targetZoneLabel,
      final int estimatedReach}) = _$PromotionImpl;

  @override
  String get id;
  @override
  String get merchantId;
  @override
  String get title;
  @override
  String get subtitle;
  @override
  DateTime get dateFrom;
  @override
  DateTime get dateTo;
  @override
  ClientType get selectedClientType;
  @override
  bool get isOnline;

  /// Local file path (when picked, before upload). Never persisted.
  @override
  String? get imagePath;

  /// Storage URL after upload (persisted in Firestore).
  @override
  String? get imageUrl;

  /// Number of times clients have viewed this promotion.
  @override
  int get viewCount;

  /// Targeted CRM segments for premium promos (values: 'vip', 'soutien', 'habitue').
  @override
  List<String> get targetSegments;

  /// Geographic broadcast zone for payant promos.
  @override
  PromotionZone? get diffusionZone;

  /// Distribution scope: 'mes_clients' | 'yuztoo' | 'ville' | 'quartier' | 'proche'.
  @override
  String? get targetScope;

  /// Human-readable zone label (e.g. "Paris 11e").
  @override
  String? get targetZoneLabel;

  /// Estimated number of clients reached (0 = unknown / not computed yet).
  @override
  int get estimatedReach;

  /// Create a copy of Promotion
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$PromotionImplCopyWith<_$PromotionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
