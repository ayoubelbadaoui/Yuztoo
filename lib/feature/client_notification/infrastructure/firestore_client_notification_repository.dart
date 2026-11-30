import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/infrastructure/tolerant_mapping.dart';

import '../../../../core/domain/core/either.dart';
import '../../../../core/domain/core/result.dart';
import '../../../../core/infrastructure/logger_service.dart';
import '../domain/entities/client_notification.dart';
import '../domain/failures/client_notification_failure.dart';
import '../domain/repositories/client_notification_repository.dart';
import 'dto/client_notification_dto.dart';

/// Firestore implementation: `users/{clientId}/notifications/{notificationId}`.
class FirestoreClientNotificationRepository
    implements ClientNotificationRepository {
  FirestoreClientNotificationRepository({
    required FirebaseFirestore firestore,
  }) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _notificationsRef(
          String clientId) =>
      _firestore
          .collection('users')
          .doc(clientId)
          .collection('notifications');

  @override
  Stream<List<ClientNotification>> watchForClient(String clientId) {
    if (clientId.isEmpty) return const Stream.empty();
    return _notificationsRef(clientId)
        .orderBy('created_at', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snap) => snap.docs.mapSkippingInvalid(
                (d) => ClientNotificationDto.fromFirestore(d, clientId).toDomain(),
                label: 'notification',
              ),
        );
  }

  @override
  Future<Result<ClientNotification>> create(
      ClientNotification notification) async {
    if (notification.clientId.isEmpty) {
      return const Left(ClientNotificationUnexpectedFailure(
          message: 'Identifiant client requis pour créer une notification.'));
    }
    try {
      final ref = _notificationsRef(notification.clientId).doc();
      final dto = ClientNotificationDto(
        id: ref.id,
        clientId: notification.clientId,
        merchantId: notification.merchantId,
        merchantName: notification.merchantName,
        type: ClientNotificationDto.typeToString(notification.type),
        title: notification.title,
        body: notification.body,
        isRead: false,
        createdAt: DateTime.now(),
        promotionId: notification.promotionId,
        sentNotificationId: notification.sentNotificationId,
      );
      await ref.set(dto.toFirestore());

      LoggerService.logInfo(
        'Client notification created',
        context: {
          'clientId': notification.clientId,
          'notificationId': ref.id,
          'type': dto.type,
        },
      );
      return Right(dto.toDomain());
    } on FirebaseException catch (e, st) {
      LoggerService.logError('Firebase error creating notification',
          error: e, stackTrace: st);
      return Left(
          ClientNotificationNetworkFailure(cause: e, stackTrace: st));
    } catch (e, st) {
      LoggerService.logError('Unexpected error creating notification',
          error: e, stackTrace: st);
      return Left(
          ClientNotificationUnexpectedFailure(cause: e, stackTrace: st));
    }
  }

  @override
  Future<Result<Unit>> markAsRead(
      String clientId, String notificationId) async {
    if (clientId.isEmpty || notificationId.isEmpty) {
      return const Right(unit);
    }
    try {
      final ref = _notificationsRef(clientId).doc(notificationId);
      final snap = await ref.get();
      if (!snap.exists) return const Right(unit);
      final data = snap.data() ?? {};
      if (data['is_read'] == true) return const Right(unit);

      await ref.update({'is_read': true});

      final sentNotifId = data['sent_notification_id'] as String?;
      final merchantId = data['merchant_id'] as String?;
      if (sentNotifId != null &&
          sentNotifId.isNotEmpty &&
          merchantId != null &&
          merchantId.isNotEmpty) {
        await _recordSentNotificationOpen(merchantId, sentNotifId);
      }
      return const Right(unit);
    } on FirebaseException catch (e, st) {
      return Left(
          ClientNotificationNetworkFailure(cause: e, stackTrace: st));
    } catch (e, st) {
      return Left(
          ClientNotificationUnexpectedFailure(cause: e, stackTrace: st));
    }
  }

  @override
  Future<Result<Unit>> markAllAsRead(String clientId) async {
    if (clientId.isEmpty) return const Right(unit);
    try {
      final snap = await _notificationsRef(clientId)
          .where('is_read', isEqualTo: false)
          .get();

      if (snap.docs.isEmpty) return const Right(unit);

      final openCounts = <String, int>{};
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.update(doc.reference, {'is_read': true});
        final data = doc.data();
        final sentNotifId = data['sent_notification_id'] as String?;
        final merchantId = data['merchant_id'] as String?;
        if (sentNotifId != null &&
            sentNotifId.isNotEmpty &&
            merchantId != null &&
            merchantId.isNotEmpty) {
          final key = '$merchantId/$sentNotifId';
          openCounts[key] = (openCounts[key] ?? 0) + 1;
        }
      }
      await batch.commit();

      // One +1 update per open (the rules accept +1 only), sent together
      // rather than one round trip after another (A24).
      await Future.wait([
        for (final entry in openCounts.entries)
          if (entry.key.split('/') case [final merchantId, final sentId])
            for (var i = 0; i < entry.value; i++)
              _recordSentNotificationOpen(merchantId, sentId),
      ]);

      LoggerService.logInfo(
        'All notifications marked as read',
        context: {'clientId': clientId, 'count': snap.docs.length},
      );
      return const Right(unit);
    } on FirebaseException catch (e, st) {
      return Left(
          ClientNotificationNetworkFailure(cause: e, stackTrace: st));
    } catch (e, st) {
      return Left(
          ClientNotificationUnexpectedFailure(cause: e, stackTrace: st));
    }
  }

  @override
  Future<Result<Unit>> deleteNotification(
      String clientId, String notificationId) async {
    if (clientId.isEmpty || notificationId.isEmpty) return const Right(unit);
    try {
      await _notificationsRef(clientId).doc(notificationId).delete();
      LoggerService.logInfo(
        'Notification deleted',
        context: {'clientId': clientId, 'notificationId': notificationId},
      );
      return const Right(unit);
    } on FirebaseException catch (e, st) {
      return Left(ClientNotificationNetworkFailure(cause: e, stackTrace: st));
    } catch (e, st) {
      return Left(
          ClientNotificationUnexpectedFailure(cause: e, stackTrace: st));
    }
  }

  @override
  Future<Result<Unit>> deleteAllNotifications(String clientId) async {
    if (clientId.isEmpty) return const Right(unit);
    try {
      // Match the watch limit so we operate on exactly what the user sees.
      final snap = await _notificationsRef(clientId)
          .orderBy('created_at', descending: true)
          .limit(50)
          .get();

      if (snap.docs.isEmpty) return const Right(unit);

      // Firestore batch allows 500 ops; our limit(50) is well under that.
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      LoggerService.logInfo(
        'All notifications deleted',
        context: {'clientId': clientId, 'count': snap.docs.length},
      );
      return const Right(unit);
    } on FirebaseException catch (e, st) {
      return Left(ClientNotificationNetworkFailure(cause: e, stackTrace: st));
    } catch (e, st) {
      return Left(
          ClientNotificationUnexpectedFailure(cause: e, stackTrace: st));
    }
  }

  /// Adds one open to the shop's sent record. Update only: the record can be
  /// gone (shop deleted) while the client's inbox row remains, and a client
  /// may never create it (rules deny that). A missing / refused record is
  /// expected then — logged as info, not reported as an error.
  Future<void> _recordSentNotificationOpen(
    String merchantId,
    String sentNotificationId,
  ) async {
    try {
      await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('sent_notifications')
          .doc(sentNotificationId)
          .update({'open_count': FieldValue.increment(1)});
    } on FirebaseException catch (e, st) {
      if (e.code == 'not-found' || e.code == 'permission-denied') {
        LoggerService.logInfo(
          'recordSentNotificationOpen: sent record unavailable (${e.code})',
          context: {
            'merchantId': merchantId,
            'sentNotificationId': sentNotificationId,
          },
        );
        return;
      }
      LoggerService.logError(
        'recordSentNotificationOpen',
        error: e,
        stackTrace: st,
        context: {
          'merchantId': merchantId,
          'sentNotificationId': sentNotificationId,
        },
      );
    } catch (e, st) {
      LoggerService.logError(
        'recordSentNotificationOpen',
        error: e,
        stackTrace: st,
        context: {
          'merchantId': merchantId,
          'sentNotificationId': sentNotificationId,
        },
      );
    }
  }
}
