import 'package:meta/meta.dart';

import '../accounting/financial_year.dart';
import '../accounting/money.dart';
import '../company/company.dart';
import '../finance/finance.dart';
import '../trading/trading_document.dart';

/// Stock position for one product in one warehouse.
@immutable
final class StockBalance {
  const StockBalance({
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.unit,
    required this.warehouseId,
    required this.warehouseName,
    required this.qtyKg,
    required this.qtyPieces,
    required this.qtyBags,
    required this.valuePaise,
    required this.reorderKg,
    required this.reorderPieces,
    required this.reorderBags,
  });

  final String productId;
  final String productCode;
  final String productName;
  final StockUnit unit;
  final String warehouseId;
  final String warehouseName;
  final double qtyKg;
  final double qtyPieces;
  final double qtyBags;
  final int valuePaise;
  final double reorderKg;
  final double reorderPieces;
  final double reorderBags;

  Money get value => Money.fromPaise(valuePaise);

  bool get isLow {
    final threshold = switch (unit) {
      StockUnit.kg => reorderKg,
      StockUnit.pieces => reorderPieces,
      StockUnit.bags => reorderBags,
    };
    if (threshold <= 0) {
      return false;
    }
    final quantity = switch (unit) {
      StockUnit.kg => qtyKg,
      StockUnit.pieces => qtyPieces,
      StockUnit.bags => qtyBags,
    };
    return quantity <= threshold;
  }
}

/// One immutable movement in the stock ledger.
@immutable
final class StockMovement {
  const StockMovement({
    required this.id,
    required this.date,
    required this.productId,
    required this.productName,
    required this.warehouseId,
    required this.warehouseName,
    required this.increase,
    required this.qtyKg,
    required this.qtyPieces,
    required this.qtyBags,
    required this.valuePaise,
    required this.sourceType,
    required this.sourceNumber,
    required this.notes,
  });

  final String id;
  final DateTime date;
  final String productId;
  final String productName;
  final String warehouseId;
  final String warehouseName;
  final bool increase;
  final double qtyKg;
  final double qtyPieces;
  final double qtyBags;
  final int valuePaise;
  final String sourceType;
  final String sourceNumber;
  final String notes;

  Money get value => Money.fromPaise(valuePaise);
}

/// Customer or supplier balance.
@immutable
final class PartyBalance {
  const PartyBalance({
    required this.party,
    required this.receivablePaise,
    required this.payablePaise,
  });

  final Party party;
  final int receivablePaise;
  final int payablePaise;

  int get netPaise => receivablePaise - payablePaise;

  Money get receivable => Money.fromPaise(receivablePaise);
  Money get payable => Money.fromPaise(payablePaise);
}

/// An unpaid or partially paid invoice.
@immutable
final class OutstandingDocument {
  const OutstandingDocument({
    required this.documentId,
    required this.number,
    required this.type,
    required this.date,
    required this.partyId,
    required this.partyName,
    required this.totalPaise,
    required this.allocatedPaise,
  });

  final String documentId;
  final String number;
  final DocumentType type;
  final DateTime date;
  final String partyId;
  final String partyName;
  final int totalPaise;
  final int allocatedPaise;

  int get outstandingPaise => totalPaise - allocatedPaise;

  Money get outstanding => Money.fromPaise(outstandingPaise);
}

/// A GSTR-1 or GSTR-3B style summary line.
@immutable
final class GstSummaryRow {
  const GstSummaryRow({
    required this.section,
    required this.description,
    required this.taxablePaise,
    required this.cgstPaise,
    required this.sgstPaise,
    required this.igstPaise,
  });

  final String section;
  final String description;
  final int taxablePaise;
  final int cgstPaise;
  final int sgstPaise;
  final int igstPaise;

  Money get taxable => Money.fromPaise(taxablePaise);
  Money get totalTax => Money.fromPaise(cgstPaise + sgstPaise + igstPaise);
}

@immutable
final class GstReport {
  const GstReport({
    required this.from,
    required this.to,
    required this.outward,
    required this.inward,
  });

  final DateTime from;
  final DateTime to;
  final List<GstSummaryRow> outward;
  final List<GstSummaryRow> inward;

  int get outputTaxPaise => outward.fold(
    0,
    (total, row) => total + row.cgstPaise + row.sgstPaise + row.igstPaise,
  );
  int get inputTaxPaise => inward.fold(
    0,
    (total, row) => total + row.cgstPaise + row.sgstPaise + row.igstPaise,
  );
  int get netPayablePaise => outputTaxPaise - inputTaxPaise;

  Money get outputTax => Money.fromPaise(outputTaxPaise);
  Money get inputTax => Money.fromPaise(inputTaxPaise);
  Money get netPayable => Money.fromPaise(netPayablePaise);
}

@immutable
final class TrialBalanceRow {
  const TrialBalanceRow({
    required this.accountId,
    required this.code,
    required this.name,
    required this.type,
    required this.debitPaise,
    required this.creditPaise,
  });

  final String accountId;
  final String code;
  final String name;
  final AccountType type;
  final int debitPaise;
  final int creditPaise;

  int get balancePaise => debitPaise - creditPaise;
  Money get debit => Money.fromPaise(debitPaise);
  Money get credit => Money.fromPaise(creditPaise);
}

@immutable
final class TrialBalanceReport {
  const TrialBalanceReport({
    required this.from,
    required this.to,
    required this.rows,
  });

  final DateTime from;
  final DateTime to;
  final List<TrialBalanceRow> rows;

  int get debitPaise => rows.fold(0, (total, row) => total + row.debitPaise);
  int get creditPaise => rows.fold(0, (total, row) => total + row.creditPaise);
  bool get isBalanced => debitPaise == creditPaise;

  Money get debit => Money.fromPaise(debitPaise);
  Money get credit => Money.fromPaise(creditPaise);
}

@immutable
final class AccountBalanceRow {
  const AccountBalanceRow({
    required this.accountId,
    required this.code,
    required this.name,
    required this.balancePaise,
  });

  final String accountId;
  final String code;
  final String name;
  final int balancePaise;

  Money get balance => Money.fromPaise(balancePaise);
}

@immutable
final class TradingAccountReport {
  const TradingAccountReport({
    required this.from,
    required this.to,
    required this.salesPaise,
    required this.salesReturnsPaise,
    required this.openingStockPaise,
    required this.purchasesPaise,
    required this.purchaseReturnsPaise,
    required this.closingStockPaise,
    required this.cogsPaise,
  });

  final DateTime from;
  final DateTime to;
  final int salesPaise;
  final int salesReturnsPaise;
  final int openingStockPaise;
  final int purchasesPaise;
  final int purchaseReturnsPaise;
  final int closingStockPaise;
  final int cogsPaise;

  int get netSalesPaise => salesPaise - salesReturnsPaise;
  int get netPurchasesPaise => purchasesPaise - purchaseReturnsPaise;
  int get costOfGoodsPaise => cogsPaise;
  int get grossProfitPaise => netSalesPaise - cogsPaise;

  Money get netSales => Money.fromPaise(netSalesPaise);
  Money get netPurchases => Money.fromPaise(netPurchasesPaise);
  Money get openingStock => Money.fromPaise(openingStockPaise);
  Money get closingStock => Money.fromPaise(closingStockPaise);
  Money get grossProfit => Money.fromPaise(grossProfitPaise);
}

@immutable
final class ProfitAndLossReport {
  const ProfitAndLossReport({
    required this.from,
    required this.to,
    required this.income,
    required this.expenses,
  });

  final DateTime from;
  final DateTime to;
  final List<AccountBalanceRow> income;
  final List<AccountBalanceRow> expenses;

  int get totalIncomePaise =>
      income.fold(0, (total, row) => total + row.balancePaise);
  int get totalExpensesPaise =>
      expenses.fold(0, (total, row) => total + row.balancePaise);
  int get netProfitPaise => totalIncomePaise - totalExpensesPaise;

  Money get totalIncome => Money.fromPaise(totalIncomePaise);
  Money get totalExpenses => Money.fromPaise(totalExpensesPaise);
  Money get netProfit => Money.fromPaise(netProfitPaise);
}

@immutable
final class BalanceSheetReport {
  const BalanceSheetReport({
    required this.asOf,
    required this.assets,
    required this.liabilities,
    required this.equity,
    required this.netProfitPaise,
  });

  final DateTime asOf;
  final List<AccountBalanceRow> assets;
  final List<AccountBalanceRow> liabilities;
  final List<AccountBalanceRow> equity;
  final int netProfitPaise;

  int get totalAssetsPaise =>
      assets.fold(0, (total, row) => total + row.balancePaise);
  int get totalLiabilitiesPaise =>
      liabilities.fold(0, (total, row) => total + row.balancePaise);
  int get totalEquityPaise =>
      equity.fold(0, (total, row) => total + row.balancePaise) + netProfitPaise;
  int get differencePaise =>
      totalAssetsPaise - totalLiabilitiesPaise - totalEquityPaise;
  bool get isBalanced => differencePaise == 0;

  Money get totalAssets => Money.fromPaise(totalAssetsPaise);
  Money get totalLiabilities => Money.fromPaise(totalLiabilitiesPaise);
  Money get totalEquity => Money.fromPaise(totalEquityPaise);
}

/// Snapshot of live figures for the dashboard.
@immutable
final class DashboardSnapshot {
  const DashboardSnapshot({
    required this.todaySalesPaise,
    required this.monthPurchasesPaise,
    required this.stockValuePaise,
    required this.receivablesPaise,
    required this.payablesPaise,
    required this.cashBankPaise,
    required this.pendingApprovals,
    required this.lowStockCount,
    required this.recentDocuments,
    required this.financialYear,
  });

  final int todaySalesPaise;
  final int monthPurchasesPaise;
  final int stockValuePaise;
  final int receivablesPaise;
  final int payablesPaise;
  final int cashBankPaise;
  final int pendingApprovals;
  final int lowStockCount;
  final List<TradingDocument> recentDocuments;
  final FinancialYear financialYear;

  Money get todaySales => Money.fromPaise(todaySalesPaise);
  Money get monthPurchases => Money.fromPaise(monthPurchasesPaise);
  Money get stockValue => Money.fromPaise(stockValuePaise);
  Money get receivables => Money.fromPaise(receivablesPaise);
  Money get payables => Money.fromPaise(payablesPaise);
  Money get cashBank => Money.fromPaise(cashBankPaise);
}

/// Financial year lock state.
@immutable
final class FinancialYearRecord {
  const FinancialYearRecord({
    required this.year,
    required this.isClosed,
    required this.closedAt,
    required this.closedByName,
  });

  final FinancialYear year;
  final bool isClosed;
  final DateTime? closedAt;
  final String? closedByName;
}

/// A verified local database backup.
@immutable
final class BackupFile {
  const BackupFile({
    required this.path,
    required this.fileName,
    required this.sizeBytes,
    required this.createdAt,
  });

  final String path;
  final String fileName;
  final int sizeBytes;
  final DateTime createdAt;
}
