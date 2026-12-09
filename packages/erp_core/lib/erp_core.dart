/// Pure Dart domain layer for the Dry Coconut Trading ERP.
///
/// This package contains money, tax, financial-year and permission primitives
/// shared by the Windows and Android clients and, later, by server-side tests.
library;

export 'src/accounting/financial_year.dart';
export 'src/accounting/gst.dart';
export 'src/accounting/gstin.dart';
export 'src/accounting/money.dart';
export 'src/common/result.dart';
export 'src/identity/permissions.dart';
export 'src/storage/document_sequence.dart';
export 'src/storage/storage_diagnostics.dart';
export 'src/storage/workspace_metadata.dart';
