// Platform sources of shell intents: App Links / QR, Android NFC taps and
// FCM (foreground, opened-app, initial message) + in-app banner taps
// (banner stream and presenter injected by the shell).
//
// SDK types stop here: the shell consumes typed [ShellIntent]s and
// [ShellPush]es. One subscription per source; [dispose] cancels them and
// removes the NFC method handler only when this source installed it.
import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../config/vitrine_qr_config.dart';
import 'logger_service.dart';

/// Something a platform source asks the shell to do.
sealed class ShellIntent {
  const ShellIntent();
}

/// Open a merchant's shop (App Link, QR or NFC tap).
final class ShopLinkIntent extends ShellIntent {
  const ShopLinkIntent(this.merchantId);
  final String merchantId;
}

/// A push was tapped (system notification or in-app banner).
final class PushTapIntent extends ShellIntent {
  const PushTapIntent(this.push);
  final ShellPush push;
}

/// A push arrived while the app is in the foreground (banner shown by the
/// source); only passage requests need the shell.
final class ForegroundPushIntent extends ShellIntent {
  const ForegroundPushIntent(this.push);
  final ShellPush push;
}

/// A push payload, decoded (see functions/src/index.ts
/// `onNotificationCreated` data block).
sealed class ShellPush {
  const ShellPush();

  /// Priority:
  ///  1. promotion-like type + merchant + promotion → [PromotionPush]
  ///  2. promotion-like type + merchant, no promotion → [PromotionInboxPush]
  ///  3. `bon_expiring` / `bon_expired` → [BonPush]
  ///  4. `loyalty_passage_validated` → [PassageValidatedPush]
  ///  5. `loyalty_passage_request` → [PassageRequestPush]
  ///  6. type contains `loyalty` → [LoyaltyPush]
  ///  7. anything else (incl. `auto`, no data) → [InboxPush]
  static ShellPush decode(Map<String, dynamic>? data) {
    if (data == null) return const InboxPush();
    String str(String key) => (data[key] ?? '').toString().trim();

    final type = str('type').toLowerCase();
    final merchantId = str('merchant_id');
    final notificationId = str('notification_id');
    final nid = notificationId.isEmpty ? null : notificationId;

    final promotionLike = type == 'promotion' ||
        type == 'promotion_created' ||
        type == 'promo' ||
        type.startsWith('promotion');
    if (promotionLike && merchantId.isNotEmpty) {
      final promotionId = str('promotion_id');
      return promotionId.isNotEmpty
          ? PromotionPush(merchantId: merchantId, promotionId: promotionId)
          : PromotionInboxPush(notificationId: nid);
    }
    if (type == 'bon_expiring' || type == 'bon_expired') {
      return const BonPush();
    }
    if (type == 'loyalty_passage_validated') {
      return const PassageValidatedPush();
    }
    if (type == 'loyalty_passage_request') {
      return PassageRequestPush(
        clientUid: str('client_uid'),
        merchantId: merchantId.isEmpty ? null : merchantId,
      );
    }
    if (type.contains('loyalty')) return const LoyaltyPush();
    return InboxPush(notificationId: nid);
  }
}

final class PromotionPush extends ShellPush {
  const PromotionPush({required this.merchantId, required this.promotionId});
  final String merchantId;
  final String promotionId;
}

final class PromotionInboxPush extends ShellPush {
  const PromotionInboxPush({this.notificationId});
  final String? notificationId;
}

final class BonPush extends ShellPush {
  const BonPush();
}

final class PassageValidatedPush extends ShellPush {
  const PassageValidatedPush();
}

/// Manual passage validation request (merchant side). [clientUid] may be
/// empty when the payload is incomplete.
final class PassageRequestPush extends ShellPush {
  const PassageRequestPush({required this.clientUid, this.merchantId});
  final String clientUid;
  final String? merchantId;
}

final class LoyaltyPush extends ShellPush {
  const LoyaltyPush();
}

final class InboxPush extends ShellPush {
  const InboxPush({this.notificationId});
  final String? notificationId;
}

class ShellLinkSource {
  ShellLinkSource({
    AppLinks? appLinks,
    required Stream<Map<String, dynamic>?> bannerTaps,
    required Future<void> Function(RemoteMessage message) showForegroundBanner,
  })  : _appLinks = appLinks ?? AppLinks(),
        _bannerTaps = bannerTaps,
        _showForegroundBanner = showForegroundBanner;

  /// Android-only channel that delivers NFC tag taps captured natively by
  /// MainActivity (NDEF_DISCOVERED: no browser / no redirect prompt).
  static const MethodChannel nfcChannel = MethodChannel('com.yuztoo.app/nfc');

  /// The source whose handler is installed on [nfcChannel]. A replaced
  /// shell is disposed after its successor started, so dispose may only
  /// remove the handler it installed itself.
  static ShellLinkSource? _nfcOwner;

  final AppLinks _appLinks;

  /// Taps on the in-app notification banner (payload data).
  final Stream<Map<String, dynamic>?> _bannerTaps;

  /// Shows the in-app banner for a foreground push.
  final Future<void> Function(RemoteMessage message) _showForegroundBanner;
  // Sync: intents reach the shell in the platform callback, in order.
  final _intents = StreamController<ShellIntent>.broadcast(sync: true);
  final _subs = <StreamSubscription<Object?>>[];
  bool _disposed = false;

  /// app_links ≥ 6 delivers the cold-start link on [AppLinks.uriLinkStream]
  /// AND from [AppLinks.getInitialLink]; the second copy is dropped.
  String? _firstStreamedLink;
  String? _initialLinkReturned;
  bool _droppedStreamDuplicate = false;

  Stream<ShellIntent> get intents => _intents.stream;

  /// Subscribes every source once (owner's initState).
  void start() {
    _subs.add(FirebaseMessaging.onMessage.listen(
      (message) {
        debugPrint('[FCM] foreground message: ${message.notification?.title}');
        _emit(ForegroundPushIntent(ShellPush.decode(message.data)));
        unawaited(_showForegroundBanner(message));
      },
      onError: _logError('FCM foreground stream error'),
    ));
    _subs.add(_bannerTaps.listen(
      (data) => _emit(PushTapIntent(ShellPush.decode(data))),
      onError: _logError('In-app notification tap stream error'),
    ));
    _subs.add(FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _emit(PushTapIntent(ShellPush.decode(message.data))),
      onError: _logError('FCM opened-app stream error'),
    ));
    _subs.add(_appLinks.uriLinkStream.listen(
      _onStreamedLink,
      onError: _logError('Deep link stream error'),
    ));
    if (defaultTargetPlatform == TargetPlatform.android) {
      _nfcOwner = this;
      nfcChannel.setMethodCallHandler((call) async {
        if (call.method == 'onNfcLink') {
          final url = call.arguments;
          final uri =
              url is String && url.isNotEmpty ? Uri.tryParse(url) : null;
          if (uri != null) _emitShopLink(uri.toString());
        }
        return null;
      });
    }
  }

  /// The link that cold-launched the app, unless the stream delivered it.
  Future<String?> initialShopLink() async {
    final uri = await _appLinks.getInitialLink();
    if (_disposed || uri == null) return null;
    final raw = uri.toString();
    if (raw == _firstStreamedLink) return null;
    _initialLinkReturned = raw;
    return _merchantIdOf(raw);
  }

  /// Android: an NFC tap that cold-launched the app before the handler was
  /// ready. Null elsewhere, on older builds or when there is none.
  Future<String?> initialNfcShopLink() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final url = await nfcChannel.invokeMethod<String>('getInitialNfcLink');
      if (_disposed || url == null || url.isEmpty) return null;
      final uri = Uri.tryParse(url);
      return uri == null ? null : _merchantIdOf(uri.toString());
    } catch (_) {
      return null; // channel not wired (older build) or no pending tap
    }
  }

  /// The push that cold-launched the app (killed state), if any.
  Future<ShellPush?> initialPush() async {
    try {
      final message = await FirebaseMessaging.instance.getInitialMessage();
      if (_disposed || message == null) return null;
      return ShellPush.decode(message.data);
    } catch (e, st) {
      LoggerService.logError(
        'FCM getInitialMessage failed',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    if (identical(_nfcOwner, this)) {
      nfcChannel.setMethodCallHandler(null);
      _nfcOwner = null;
    }
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    await _intents.close();
  }

  void _onStreamedLink(Uri uri) {
    final raw = uri.toString();
    if (!_droppedStreamDuplicate && raw == _initialLinkReturned) {
      _droppedStreamDuplicate = true;
      return;
    }
    _firstStreamedLink ??= raw;
    _emitShopLink(raw);
  }

  void _emitShopLink(String raw) {
    final id = _merchantIdOf(raw);
    if (id != null) _emit(ShopLinkIntent(id));
  }

  static String? _merchantIdOf(String raw) {
    final id = VitrineQrConfig.tryParseMerchantId(raw);
    return id == null || id.isEmpty ? null : id;
  }

  void _emit(ShellIntent intent) {
    if (!_disposed) _intents.add(intent);
  }

  static void Function(Object, StackTrace) _logError(String message) =>
      (Object e, StackTrace st) =>
          LoggerService.logError(message, error: e, stackTrace: st);
}
