import 'package:flutter/foundation.dart';

/// A user-facing module of the trading ERP and the phase that delivers it.
@immutable
final class ErpModule {
  const ErpModule({required this.id, required this.phase});

  final String id;
  final int phase;

  /// Every catalogue module is delivered in the complete ERP release.
  bool get isAvailable => true;

  @override
  bool operator ==(Object other) => other is ErpModule && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ErpModule($id, phase $phase)';
}
