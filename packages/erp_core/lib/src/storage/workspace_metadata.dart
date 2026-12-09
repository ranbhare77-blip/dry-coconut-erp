import 'package:meta/meta.dart';

/// Identity and lifetime information for the local ERP workspace.
///
/// The installation ID is generated once on the device and stays stable across
/// restarts. It is support metadata, not a login or a cloud identifier.
@immutable
final class WorkspaceMetadata {
  const WorkspaceMetadata({
    required this.installationId,
    required this.createdAt,
    required this.lastOpenedAt,
  });

  final String installationId;
  final DateTime createdAt;
  final DateTime lastOpenedAt;

  WorkspaceMetadata copyWith({DateTime? lastOpenedAt}) {
    return WorkspaceMetadata(
      installationId: installationId,
      createdAt: createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WorkspaceMetadata &&
      other.installationId == installationId &&
      other.createdAt == createdAt &&
      other.lastOpenedAt == lastOpenedAt;

  @override
  int get hashCode => Object.hash(installationId, createdAt, lastOpenedAt);

  @override
  String toString() =>
      'WorkspaceMetadata($installationId, created $createdAt, '
      'opened $lastOpenedAt)';
}

/// Loads the stable workspace identity, creating it on first launch.
abstract interface class WorkspaceMetadataRepository {
  /// Returns the workspace identity and records the current open time.
  ///
  /// [openedAt] exists so tests and future import flows can supply a clock.
  Future<WorkspaceMetadata> loadOrCreate({DateTime? openedAt});
}
