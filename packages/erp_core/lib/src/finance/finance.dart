import 'package:meta/meta.dart';

import '../accounting/money.dart';

/// Chart-of-accounts classification.
enum AccountType {
  asset('asset', true),
  liability('liability', false),
  equity('equity', false),
  income('income', false),
  expense('expense', true);

  const AccountType(this.code, this.isDebitNature);

  final String code;
  final bool isDebitNature;

  static AccountType fromCode(String code) => values.firstWhere(
    (type) => type.code == code,
    orElse: () => AccountType.expense,
  );
}

/// A ledger account, including cash and bank treasury accounts.
@immutable
final class Account {
  const Account({
    required this.id,
    required this.code,
    required this.name,
    required this.type,
    required this.isSystem,
    required this.isTreasury,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String name;
  final AccountType type;
  final bool isSystem;
  final bool isTreasury;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  Account copyWith({
    String? code,
    String? name,
    AccountType? type,
    bool? isTreasury,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return Account(
      id: id,
      code: code ?? this.code,
      name: name ?? this.name,
      type: type ?? this.type,
      isSystem: isSystem,
      isTreasury: isTreasury ?? this.isTreasury,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

enum VoucherType {
  receipt('receipt'),
  payment('payment'),
  expense('expense');

  const VoucherType(this.code);

  final String code;

  bool get isReceipt => this == receipt;

  static VoucherType fromCode(String code) => values.firstWhere(
    (type) => type.code == code,
    orElse: () => VoucherType.receipt,
  );
}

enum VoucherStatus {
  draft('draft'),
  pendingApproval('pending_approval'),
  approved('approved'),
  rejected('rejected'),
  cancelled('cancelled');

  const VoucherStatus(this.code);

  final String code;

  bool get isOpen =>
      this == draft || this == pendingApproval || this == rejected;

  static VoucherStatus fromCode(String code) => values.firstWhere(
    (status) => status.code == code,
    orElse: () => VoucherStatus.draft,
  );
}

/// Application of a receipt or payment to an invoice.
@immutable
final class VoucherAllocation {
  const VoucherAllocation({
    required this.documentId,
    required this.documentNumber,
    required this.documentType,
    required this.amountPaise,
  });

  final String documentId;
  final String documentNumber;
  final String documentType;
  final int amountPaise;

  Money get amount => Money.fromPaise(amountPaise);
}

/// A receipt, supplier payment or expense voucher.
@immutable
final class Voucher {
  const Voucher({
    required this.id,
    required this.type,
    required this.status,
    required this.voucherNumber,
    required this.partyId,
    required this.accountId,
    required this.expenseAccountId,
    required this.date,
    required this.amountPaise,
    required this.gstPaise,
    required this.mode,
    required this.reference,
    required this.category,
    required this.notes,
    required this.createdById,
    required this.createdByName,
    required this.approvedById,
    required this.approvedByName,
    required this.approvedAt,
    required this.cancellationReason,
    required this.createdAt,
    required this.updatedAt,
    required this.allocations,
    this.partyName = '',
    this.accountName = '',
    this.expenseAccountName = '',
  });

  final String id;
  final VoucherType type;
  final VoucherStatus status;
  final String? voucherNumber;
  final String? partyId;
  final String accountId;
  final String? expenseAccountId;
  final DateTime date;
  final int amountPaise;
  final int gstPaise;
  final String mode;
  final String reference;
  final String category;
  final String notes;
  final String createdById;
  final String createdByName;
  final String? approvedById;
  final String? approvedByName;
  final DateTime? approvedAt;
  final String? cancellationReason;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<VoucherAllocation> allocations;

  final String partyName;
  final String accountName;
  final String expenseAccountName;

  Money get amount => Money.fromPaise(amountPaise);

  bool get isEditable =>
      status == VoucherStatus.draft || status == VoucherStatus.rejected;

  String get displayNumber =>
      voucherNumber ?? 'Draft · ${id.substring(0, id.length.clamp(0, 8))}';

  Voucher copyWith({
    VoucherType? type,
    VoucherStatus? status,
    String? voucherNumber,
    String? partyId,
    String? accountId,
    String? expenseAccountId,
    DateTime? date,
    int? amountPaise,
    int? gstPaise,
    String? mode,
    String? reference,
    String? category,
    String? notes,
    String? approvedById,
    String? approvedByName,
    DateTime? approvedAt,
    String? cancellationReason,
    DateTime? updatedAt,
    List<VoucherAllocation>? allocations,
    String? partyName,
    String? accountName,
    String? expenseAccountName,
  }) {
    return Voucher(
      id: id,
      type: type ?? this.type,
      status: status ?? this.status,
      voucherNumber: voucherNumber ?? this.voucherNumber,
      partyId: partyId ?? this.partyId,
      accountId: accountId ?? this.accountId,
      expenseAccountId: expenseAccountId ?? this.expenseAccountId,
      date: date ?? this.date,
      amountPaise: amountPaise ?? this.amountPaise,
      gstPaise: gstPaise ?? this.gstPaise,
      mode: mode ?? this.mode,
      reference: reference ?? this.reference,
      category: category ?? this.category,
      notes: notes ?? this.notes,
      createdById: createdById,
      createdByName: createdByName,
      approvedById: approvedById ?? this.approvedById,
      approvedByName: approvedByName ?? this.approvedByName,
      approvedAt: approvedAt ?? this.approvedAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      allocations: allocations ?? this.allocations,
      partyName: partyName ?? this.partyName,
      accountName: accountName ?? this.accountName,
      expenseAccountName: expenseAccountName ?? this.expenseAccountName,
    );
  }
}

/// One side of a manual journal entry.
@immutable
final class JournalLineInput {
  const JournalLineInput({
    required this.accountId,
    required this.debitPaise,
    required this.creditPaise,
    this.notes = '',
  });

  final String accountId;
  final int debitPaise;
  final int creditPaise;
  final String notes;
}

/// A persisted journal line.
@immutable
final class JournalLine {
  const JournalLine({
    required this.accountId,
    required this.accountCode,
    required this.accountName,
    required this.debitPaise,
    required this.creditPaise,
    required this.notes,
  });

  final String accountId;
  final String accountCode;
  final String accountName;
  final int debitPaise;
  final int creditPaise;
  final String notes;

  Money get debit => Money.fromPaise(debitPaise);
  Money get credit => Money.fromPaise(creditPaise);
}

/// A balanced double-entry journal.
@immutable
final class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.voucherNumber,
    required this.date,
    required this.narration,
    required this.sourceType,
    required this.sourceId,
    required this.createdByName,
    required this.createdAt,
    required this.lines,
  });

  final String id;
  final String voucherNumber;
  final DateTime date;
  final String narration;
  final String sourceType;
  final String? sourceId;
  final String createdByName;
  final DateTime createdAt;
  final List<JournalLine> lines;

  int get debitPaise => lines.fold(0, (total, line) => total + line.debitPaise);

  int get creditPaise =>
      lines.fold(0, (total, line) => total + line.creditPaise);

  Money get total => Money.fromPaise(debitPaise);
}

/// A running-balance ledger row.
@immutable
final class LedgerRow {
  const LedgerRow({
    required this.date,
    required this.voucherNumber,
    required this.narration,
    required this.debitPaise,
    required this.creditPaise,
    required this.balancePaise,
  });

  final DateTime date;
  final String voucherNumber;
  final String narration;
  final int debitPaise;
  final int creditPaise;
  final int balancePaise;

  Money get balance => Money.fromPaise(balancePaise);
}
