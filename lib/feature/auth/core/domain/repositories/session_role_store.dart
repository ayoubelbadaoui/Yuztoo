import '../../../../../types.dart';

/// Last client vs merchant shell chosen on this device, per account.
///
/// Port over the local role cache (see RoleCacheService): best-effort, a
/// failed read is "no cached role".
abstract interface class SessionRoleStore {
  /// When [userId] is set the role is also stored for that account, so
  /// another login on the same device does not inherit it.
  Future<void> saveLastSelectedRole(UserRole role, {String? userId});

  /// The account's role when known, else the device-wide last role.
  Future<UserRole?> readLastSelectedRole({String? userId});
}
