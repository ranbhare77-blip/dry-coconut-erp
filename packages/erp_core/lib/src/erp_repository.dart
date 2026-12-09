import 'accounting/financial_year.dart';
import 'company/company.dart';
import 'finance/finance.dart';
import 'identity/app_user.dart';
import 'identity/permissions.dart';
import 'reporting/reporting.dart';
import 'trading/trading_document.dart';

/// The complete local ERP contract consumed by the application layer.
///
/// Every method enforces permissions, validates its inputs and writes through
/// the same transaction that posts stock and double-entry journals.
abstract interface class ErpRepository {
  /// Seeds system accounts and the default warehouse. Safe to call twice.
  Future<void> initialize();

  // Identity -----------------------------------------------------------------

  Stream<List<AppUser>> watchUsers();
  Future<List<AppUser>> listUsers();
  Future<bool> hasUsers();
  Future<AppUser> createOwner({required String name, required String pin});
  Future<AppUser> addUser({
    required String name,
    required AppRole role,
    required String pin,
    required AppUser actor,
  });
  Future<void> updateUser({
    required String userId,
    required AppRole role,
    required bool isActive,
    required AppUser actor,
  });
  Future<void> resetPin({
    required String userId,
    required String pin,
    required AppUser actor,
  });
  Future<AppUser> signIn({required String userId, required String pin});
  Future<void> recordSignOut(AppUser user);

  Stream<List<AuditEntry>> watchAudit({int limit = 200});
  Future<List<AuditEntry>> listAudit({int limit = 200});
  Future<int> verifyAuditChain();

  // Company and masters ------------------------------------------------------

  Stream<CompanyProfile?> watchCompany();
  Future<CompanyProfile?> loadCompany();
  Future<void> saveCompany({
    required CompanyProfile profile,
    required AppUser actor,
  });

  Stream<List<Party>> watchParties({
    PartyKind? kind,
    bool includeInactive = false,
  });
  Future<List<Party>> listParties({
    PartyKind? kind,
    bool includeInactive = false,
  });
  Future<Party?> loadParty(String id);
  Future<void> saveParty({required Party party, required AppUser actor});

  Stream<List<Product>> watchProducts({bool includeInactive = false});
  Future<List<Product>> listProducts({bool includeInactive = false});
  Future<void> saveProduct({required Product product, required AppUser actor});

  Stream<List<Warehouse>> watchWarehouses({bool includeInactive = false});
  Future<List<Warehouse>> listWarehouses({bool includeInactive = false});
  Future<void> saveWarehouse({
    required Warehouse warehouse,
    required AppUser actor,
  });

  Stream<List<Account>> watchAccounts({bool includeInactive = false});
  Future<List<Account>> listAccounts({bool includeInactive = false});
  Future<void> saveAccount({
    required Account account,
    required AppUser actor,
    int openingBalancePaise = 0,
    bool isTreasury = false,
  });

  // Trading documents --------------------------------------------------------

  Stream<List<TradingDocument>> watchDocuments({
    DocumentType? type,
    DocumentStatus? status,
    DateTime? from,
    DateTime? to,
  });
  Future<List<TradingDocument>> listDocuments({
    DocumentType? type,
    DocumentStatus? status,
    DateTime? from,
    DateTime? to,
  });
  Future<TradingDocument?> loadDocument(String id);
  Future<String> previewDocumentNumber(DocumentType type, DateTime date);
  Future<TradingDocument> saveDocument({
    required TradingDocument document,
    required AppUser actor,
    required bool submit,
  });
  Future<void> approveDocument({
    required String documentId,
    required AppUser actor,
  });
  Future<void> rejectDocument({
    required String documentId,
    required AppUser actor,
    String? reason,
  });
  Future<void> cancelDocument({
    required String documentId,
    required AppUser actor,
    required String reason,
  });
  Future<int> pendingApprovalCount();

  // Vouchers -----------------------------------------------------------------

  Stream<List<Voucher>> watchVouchers({
    VoucherType? type,
    VoucherStatus? status,
    DateTime? from,
    DateTime? to,
  });
  Future<List<Voucher>> listVouchers({
    VoucherType? type,
    VoucherStatus? status,
    DateTime? from,
    DateTime? to,
  });
  Future<Voucher?> loadVoucher(String id);
  Future<String> previewVoucherNumber(VoucherType type, DateTime date);
  Future<Voucher> saveVoucher({
    required Voucher voucher,
    required AppUser actor,
    required bool submit,
  });
  Future<void> approveVoucher({
    required String voucherId,
    required AppUser actor,
  });
  Future<void> cancelVoucher({
    required String voucherId,
    required AppUser actor,
    required String reason,
  });
  Future<List<OutstandingDocument>> outstandingInvoices({
    required PartyKind kind,
    String? partyId,
  });

  // Manual journals ----------------------------------------------------------

  Stream<List<JournalEntry>> watchJournalEntries({
    DateTime? from,
    DateTime? to,
  });
  Future<List<JournalEntry>> listJournalEntries({DateTime? from, DateTime? to});
  Future<JournalEntry> postJournal({
    required DateTime date,
    required String narration,
    required List<JournalLineInput> lines,
    required AppUser actor,
  });
  Future<List<LedgerRow>> accountLedger({
    required String accountId,
    required DateTime from,
    required DateTime to,
  });
  Future<List<LedgerRow>> partyLedger({
    required String partyId,
    required DateTime from,
    required DateTime to,
  });

  // Stock --------------------------------------------------------------------

  Stream<List<StockBalance>> watchStock({String? warehouseId});
  Future<List<StockBalance>> stockBalances({String? warehouseId});
  Stream<List<StockMovement>> watchStockMovements({
    String? productId,
    String? warehouseId,
    int limit = 200,
  });
  Future<List<StockMovement>> stockMovements({
    String? productId,
    String? warehouseId,
    int limit = 200,
  });
  Future<void> adjustStock({
    required String productId,
    required String warehouseId,
    required double qtyKg,
    required double qtyPieces,
    required double qtyBags,
    required bool increase,
    required int valuePaise,
    required String reason,
    bool opening = false,
    required AppUser actor,
  });

  // Reports ------------------------------------------------------------------

  Future<DashboardSnapshot> dashboard(DateTime now);
  Future<List<PartyBalance>> partyBalances({PartyKind? kind});
  Future<GstReport> gstReport({required DateTime from, required DateTime to});
  Future<TrialBalanceReport> trialBalance({
    required DateTime from,
    required DateTime to,
  });
  Future<TradingAccountReport> tradingAccount(FinancialYear year);
  Future<ProfitAndLossReport> profitAndLoss({
    required DateTime from,
    required DateTime to,
  });
  Future<BalanceSheetReport> balanceSheet(DateTime asOf);
  Future<List<FinancialYearRecord>> financialYears();
  Future<void> setFinancialYearClosed({
    required int startYear,
    required bool closed,
    required AppUser actor,
  });

  // Backup -------------------------------------------------------------------

  Future<List<BackupFile>> listBackups();
  Future<BackupFile> createBackup();
  Future<void> restoreBackup(String path);
}
