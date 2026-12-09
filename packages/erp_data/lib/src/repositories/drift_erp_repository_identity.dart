part of 'drift_erp_repository.dart';

mixin _IdentityRepository on _RepositoryCore {
  @override
  Stream<List<AppUser>> watchUsers() => _watch(listUsers);

  @override
  Future<List<AppUser>> listUsers() async {
    final rows =
        await (_database.select(_database.users)
              ..orderBy(<OrderClauseGenerator<$UsersTable>>[
                (table) => OrderingTerm.asc(table.createdAt),
              ]))
            .get();
    return rows.map(_mapUser).toList(growable: false);
  }

  @override
  Future<bool> hasUsers() async {
    final row = await _database
        .customSelect('SELECT COUNT(*) AS value FROM users')
        .getSingle();
    return row.read<int>('value') > 0;
  }

  @override
  Future<AppUser> createOwner({
    required String name,
    required String pin,
  }) async {
    final cleanName = _requireText(name, 'Name', maxLength: 80);
    _validatePin(pin);
    return _database.transaction(() async {
      if (await hasUsers()) {
        throw const ConflictFailure(
          'This workspace already has users.',
          code: 'owner_exists',
        );
      }
      final now = _now;
      final id = _newId();
      final salt = PinHasher.createSalt();
      final hash = PinHasher.hash(pin: pin, salt: salt);
      await _database
          .into(_database.users)
          .insert(
            UsersCompanion.insert(
              id: id,
              name: cleanName,
              role: AppRole.owner.name,
              pinHash: hash,
              pinSalt: salt,
              isActive: const Value<bool>(true),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _audit(
        userId: id,
        userName: cleanName,
        action: 'owner.created',
        entityType: 'user',
        entityId: id,
        summary: 'Workspace owner $cleanName created.',
      );
      final row = await (_database.select(
        _database.users,
      )..where((table) => table.id.equals(id))).getSingle();
      return _mapUser(row);
    });
  }

  @override
  Future<AppUser> addUser({
    required String name,
    required AppRole role,
    required String pin,
    required AppUser actor,
  }) async {
    _require(actor, AppPermission.manageUsers);
    final cleanName = _requireText(name, 'Name', maxLength: 80);
    _validatePin(pin);
    if (role == AppRole.owner && actor.role != AppRole.owner) {
      throw const UnauthorizedFailure(
        'Only the owner can create another owner.',
        code: 'permission_denied',
      );
    }
    return _database.transaction(() async {
      final users = await listUsers();
      if (users.any(
        (user) => user.name.toLowerCase() == cleanName.toLowerCase(),
      )) {
        throw const ConflictFailure(
          'A user with this name already exists.',
          code: 'duplicate_user',
        );
      }
      final now = _now;
      final id = _newId();
      final salt = PinHasher.createSalt();
      await _database
          .into(_database.users)
          .insert(
            UsersCompanion.insert(
              id: id,
              name: cleanName,
              role: role.name,
              pinHash: PinHasher.hash(pin: pin, salt: salt),
              pinSalt: salt,
              isActive: const Value<bool>(true),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: 'user.created',
        entityType: 'user',
        entityId: id,
        summary: '${role.name} user $cleanName created.',
      );
      final row = await (_database.select(
        _database.users,
      )..where((table) => table.id.equals(id))).getSingle();
      return _mapUser(row);
    });
  }

  @override
  Future<void> updateUser({
    required String userId,
    required AppRole role,
    required bool isActive,
    required AppUser actor,
  }) async {
    _require(actor, AppPermission.manageUsers);
    await _database.transaction(() async {
      final row = await (_database.select(
        _database.users,
      )..where((table) => table.id.equals(userId))).getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('User not found.');
      }
      if (userId == actor.id && !isActive) {
        throw const ConflictFailure(
          'You cannot disable your own account.',
          code: 'cannot_disable_self',
        );
      }
      final activeOwners =
          await (_database.select(_database.users)..where(
                (table) =>
                    table.role.equals(AppRole.owner.name) &
                    table.isActive.equals(true),
              ))
              .get();
      final isLastOwner =
          row.role == AppRole.owner.name &&
          row.isActive &&
          activeOwners.length <= 1;
      if (isLastOwner && (!isActive || role != AppRole.owner)) {
        throw const ConflictFailure(
          'At least one active owner is required.',
          code: 'last_owner',
        );
      }
      if (role == AppRole.owner && actor.role != AppRole.owner) {
        throw const UnauthorizedFailure(
          'Only the owner can assign the owner role.',
          code: 'permission_denied',
        );
      }
      await (_database.update(
        _database.users,
      )..where((table) => table.id.equals(userId))).write(
        UsersCompanion(
          role: Value<String>(role.name),
          isActive: Value<bool>(isActive),
          updatedAt: Value<DateTime>(_now),
        ),
      );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: isActive ? 'user.updated' : 'user.disabled',
        entityType: 'user',
        entityId: userId,
        summary:
            'User ${row.name} set to ${role.name}'
            '${isActive ? '' : ' and disabled'}.',
      );
    });
  }

  @override
  Future<void> resetPin({
    required String userId,
    required String pin,
    required AppUser actor,
  }) async {
    _require(actor, AppPermission.manageUsers);
    _validatePin(pin);
    await _database.transaction(() async {
      final row = await (_database.select(
        _database.users,
      )..where((table) => table.id.equals(userId))).getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('User not found.');
      }
      final salt = PinHasher.createSalt();
      await (_database.update(
        _database.users,
      )..where((table) => table.id.equals(userId))).write(
        UsersCompanion(
          pinHash: Value<String>(PinHasher.hash(pin: pin, salt: salt)),
          pinSalt: Value<String>(salt),
          failedAttempts: const Value<int>(0),
          lockedUntil: const Value<DateTime?>(null),
          updatedAt: Value<DateTime>(_now),
        ),
      );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: 'user.pin_reset',
        entityType: 'user',
        entityId: userId,
        summary: 'PIN reset for ${row.name}.',
      );
    });
  }

  @override
  Future<AppUser> signIn({required String userId, required String pin}) async {
    return _database.transaction(() async {
      final row = await (_database.select(
        _database.users,
      )..where((table) => table.id.equals(userId))).getSingleOrNull();
      if (row == null) {
        throw const UnauthorizedFailure(
          'User not found.',
          code: 'invalid_credentials',
        );
      }
      if (!row.isActive) {
        throw UnauthorizedFailure(
          '${row.name} is disabled. Contact the owner.',
          code: 'user_inactive',
        );
      }
      final now = _now;
      final lockedUntil = row.lockedUntil;
      if (lockedUntil != null && lockedUntil.toUtc().isAfter(now)) {
        throw UnauthorizedFailure(
          'Too many attempts. Try again in a minute.',
          code: 'user_locked',
        );
      }
      final valid = PinHasher.verify(
        pin: pin,
        salt: row.pinSalt,
        expectedHash: row.pinHash,
      );
      if (!valid) {
        final attempts = row.failedAttempts + 1;
        final lock = attempts >= 5 ? now.add(const Duration(minutes: 2)) : null;
        await (_database.update(
          _database.users,
        )..where((table) => table.id.equals(userId))).write(
          UsersCompanion(
            failedAttempts: Value<int>(lock == null ? attempts : 0),
            lockedUntil: Value<DateTime?>(lock),
            updatedAt: Value<DateTime>(now),
          ),
        );
        await _audit(
          userId: row.id,
          userName: row.name,
          action: 'auth.failed',
          entityType: 'user',
          entityId: row.id,
          summary: 'Failed sign-in attempt.',
        );
        if (lock != null) {
          throw const UnauthorizedFailure(
            'Too many attempts. The account is locked for two minutes.',
            code: 'user_locked',
          );
        }
        throw const UnauthorizedFailure(
          'The PIN is incorrect.',
          code: 'invalid_credentials',
        );
      }
      await (_database.update(
        _database.users,
      )..where((table) => table.id.equals(userId))).write(
        UsersCompanion(
          failedAttempts: const Value<int>(0),
          lockedUntil: const Value<DateTime?>(null),
          lastLoginAt: Value<DateTime>(now),
          updatedAt: Value<DateTime>(now),
        ),
      );
      await _audit(
        userId: row.id,
        userName: row.name,
        action: 'auth.signed_in',
        entityType: 'user',
        entityId: row.id,
        summary: '${row.name} signed in.',
      );
      final updated = await (_database.select(
        _database.users,
      )..where((table) => table.id.equals(userId))).getSingle();
      return _mapUser(updated);
    });
  }

  @override
  Future<void> recordSignOut(AppUser user) async {
    await _database.transaction(() async {
      await _audit(
        userId: user.id,
        userName: user.name,
        action: 'auth.signed_out',
        entityType: 'user',
        entityId: user.id,
        summary: '${user.name} signed out.',
      );
    });
  }

  @override
  Stream<List<AuditEntry>> watchAudit({int limit = 200}) =>
      _watch(() => listAudit(limit: limit));

  @override
  Future<List<AuditEntry>> listAudit({int limit = 200}) async {
    final rows =
        await (_database.select(_database.auditLogs)
              ..orderBy(<OrderClauseGenerator<$AuditLogsTable>>[
                (table) => OrderingTerm.desc(table.sequence),
              ])
              ..limit(limit.clamp(1, 2000)))
            .get();
    return rows.map(_mapAudit).toList(growable: false);
  }

  @override
  Future<int> verifyAuditChain() async {
    final rows =
        await (_database.select(_database.auditLogs)
              ..orderBy(<OrderClauseGenerator<$AuditLogsTable>>[
                (table) => OrderingTerm.asc(table.sequence),
              ]))
            .get();
    var previous = 'GENESIS';
    for (final row in rows) {
      if (row.previousHash != previous) {
        throw StorageFailure(
          'The audit trail is broken at entry #${row.sequence}.',
          code: 'audit_chain_broken',
        );
      }
      final payload = <String>[
        row.previousHash,
        row.id,
        row.occurredAt.toUtc().toIso8601String(),
        row.userId,
        row.userName,
        row.action,
        row.entityType,
        row.entityId,
        row.summary,
      ].join('\u001f');
      if (_sha256(payload) != row.hash) {
        throw StorageFailure(
          'The audit trail signature is invalid at entry #${row.sequence}.',
          code: 'audit_chain_broken',
        );
      }
      previous = row.hash;
    }
    return rows.length;
  }
}
