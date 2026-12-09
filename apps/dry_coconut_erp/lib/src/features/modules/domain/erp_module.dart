import 'package:flutter/foundation.dart';

/// A user-facing module of the trading ERP and the phase that delivers it.
@immutable
final class ErpModule {
  const ErpModule({required this.id, required this.phase});

  final String id;
  final int phase;

  /// Only the dashboard is delivered in Phase 1.
  bool get isAvailable => phase == 1;

  @override
  bool operator ==(Object other) => other is ErpModule && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ErpModule($id, phase $phase)';
}
