import 'package:meta/meta.dart';

import '../identity/permissions.dart';

/// A local user of this workspace.
@immutable
final class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.role,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.lastLoginAt,
  });

  final String id;
  final String name;
  final AppRole role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastLoginAt;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  bool can(AppPermission permission) => roleCan(role, permission);

  @override
  String toString() => '$name (${role.name})';
}

/// One immutable entry in the tamper-evident audit trail.
@immutable
final class AuditEntry {
  const AuditEntry({
    required this.sequence,
    required this.id,
    required this.occurredAt,
    required this.userId,
    required this.userName,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.summary,
    required this.previousHash,
    required this.hash,
  });

  final int sequence;
  final String id;
  final DateTime occurredAt;
  final String userId;
  final String userName;
  final String action;
  final String entityType;
  final String entityId;
  final String summary;
  final String previousHash;
  final String hash;

  @override
  String toString() => '#$sequence ${occurredAt.toIso8601String()} $action';
}
