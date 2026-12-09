import 'package:erp_core/erp_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repository/repository_provider.dart';

ErpRepository _repo(Ref ref) => ref.watch(erpRepositoryProvider);

// Masters ---------------------------------------------------------------------

final companyProvider = StreamProvider<CompanyProfile?>(
  (ref) => _repo(ref).watchCompany(),
);

final usersProvider = StreamProvider<List<AppUser>>(
  (ref) => _repo(ref).watchUsers(),
);

final partiesProvider = StreamProvider.family<List<Party>, PartyKind?>((
  ref,
  kind,
) {
  return _repo(ref).watchParties(kind: kind, includeInactive: true);
});

final partyBalancesProvider =
    FutureProvider.family<List<PartyBalance>, PartyKind?>(
      (ref, kind) => _repo(ref).partyBalances(kind: kind),
    );

final productsProvider = StreamProvider.family<List<Product>, bool>((
  ref,
  includeInactive,
) {
  return _repo(ref).watchProducts(includeInactive: includeInactive);
});

final warehousesProvider = StreamProvider.family<List<Warehouse>, bool>((
  ref,
  includeInactive,
) {
  return _repo(ref).watchWarehouses(includeInactive: includeInactive);
});

final accountsProvider = StreamProvider.family<List<Account>, bool>((
  ref,
  includeInactive,
) {
  return _repo(ref).watchAccounts(includeInactive: includeInactive);
});

// Trading ---------------------------------------------------------------------

typedef DocumentQuery = ({DocumentType? type, DocumentStatus? status});

final documentsProvider =
    StreamProvider.family<List<TradingDocument>, DocumentQuery>((ref, query) {
      return _repo(ref).watchDocuments(type: query.type, status: query.status);
    });

final documentProvider = FutureProvider.family<TradingDocument?, String>((
  ref,
  id,
) {
  return _repo(ref).loadDocument(id);
});

final pendingApprovalProvider = FutureProvider<int>(
  (ref) => _repo(ref).pendingApprovalCount(),
);

typedef VoucherQuery = ({VoucherType? type, VoucherStatus? status});

final vouchersProvider = StreamProvider.family<List<Voucher>, VoucherQuery>((
  ref,
  query,
) {
  return _repo(ref).watchVouchers(type: query.type, status: query.status);
});

typedef DateQuery = ({DateTime? from, DateTime? to});

final journalEntriesProvider =
    StreamProvider.family<List<JournalEntry>, DateQuery>((ref, query) {
      return _repo(ref).watchJournalEntries(from: query.from, to: query.to);
    });

final outstandingProvider =
    FutureProvider.family<List<OutstandingDocument>, PartyKind>((ref, kind) {
      return _repo(ref).outstandingInvoices(kind: kind);
    });

// Stock -----------------------------------------------------------------------

final stockProvider = StreamProvider.family<List<StockBalance>, String?>((
  ref,
  warehouseId,
) {
  return _repo(ref).watchStock(warehouseId: warehouseId);
});

typedef MovementQuery = ({String? productId, String? warehouseId});

final stockMovementsProvider =
    StreamProvider.family<List<StockMovement>, MovementQuery>((ref, query) {
      return _repo(ref).watchStockMovements(
        productId: query.productId,
        warehouseId: query.warehouseId,
      );
    });

// Reports ---------------------------------------------------------------------

final dashboardProvider = FutureProvider<DashboardSnapshot>(
  (ref) => _repo(ref).dashboard(DateTime.now()),
);

typedef RangeQuery = ({DateTime from, DateTime to});

final gstReportProvider = FutureProvider.family<GstReport, RangeQuery>((
  ref,
  query,
) {
  return _repo(ref).gstReport(from: query.from, to: query.to);
});

final trialBalanceProvider =
    FutureProvider.family<TrialBalanceReport, RangeQuery>(
      (ref, query) => _repo(ref).trialBalance(from: query.from, to: query.to),
    );

final profitAndLossProvider =
    FutureProvider.family<ProfitAndLossReport, RangeQuery>((ref, query) {
      return _repo(ref).profitAndLoss(from: query.from, to: query.to);
    });

final balanceSheetProvider =
    FutureProvider.family<BalanceSheetReport, DateTime>((ref, asOf) {
      return _repo(ref).balanceSheet(asOf);
    });

final tradingAccountProvider = FutureProvider.family<TradingAccountReport, int>(
  (ref, startYear) {
    return _repo(ref).tradingAccount(FinancialYear(startYear));
  },
);

final financialYearsProvider = FutureProvider<List<FinancialYearRecord>>(
  (ref) => _repo(ref).financialYears(),
);

final auditProvider = StreamProvider<List<AuditEntry>>(
  (ref) => _repo(ref).watchAudit(limit: 300),
);

final backupsProvider = FutureProvider<List<BackupFile>>(
  (ref) => _repo(ref).listBackups(),
);

// Ledgers ---------------------------------------------------------------------

typedef LedgerQuery = ({String accountId, DateTime from, DateTime to});

final accountLedgerProvider =
    FutureProvider.family<List<LedgerRow>, LedgerQuery>((ref, query) {
      return _repo(ref).accountLedger(
        accountId: query.accountId,
        from: query.from,
        to: query.to,
      );
    });

final partyLedgerProvider = FutureProvider.family<List<LedgerRow>, LedgerQuery>(
  (ref, query) {
    return _repo(
      ref,
    ).partyLedger(partyId: query.accountId, from: query.from, to: query.to);
  },
);

/// Invalidates read-once report data after a write.
void refreshReports(WidgetRef ref) {
  ref.invalidate(dashboardProvider);
  ref.invalidate(pendingApprovalProvider);
  ref.invalidate(trialBalanceProvider);
  ref.invalidate(profitAndLossProvider);
  ref.invalidate(balanceSheetProvider);
  ref.invalidate(tradingAccountProvider);
  ref.invalidate(gstReportProvider);
  ref.invalidate(financialYearsProvider);
  ref.invalidate(auditProvider);
  ref.invalidate(partyBalancesProvider);
  ref.invalidate(outstandingProvider);
}
