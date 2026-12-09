import 'package:erp_core/erp_core.dart';

import 'app_localizations.dart';

/// User-facing names for domain enums, translated on the fly.
extension ErpLabels on AppLocalizations {
  String roleLabel(AppRole role) => switch (role) {
    AppRole.owner => t('Owner', 'मालक'),
    AppRole.accountant => t('Accountant', 'लेखापाल'),
    AppRole.staff => t('Staff', 'कर्मचारी'),
  };

  String documentTypeLabel(DocumentType type) => switch (type) {
    DocumentType.purchase => t('Purchase', 'खरेदी'),
    DocumentType.sale => t('Sale', 'विक्री'),
    DocumentType.purchaseReturn => t('Purchase return', 'खरेदी परत'),
    DocumentType.saleReturn => t('Sale return', 'विक्री परत'),
  };

  String documentStatusLabel(DocumentStatus status) => switch (status) {
    DocumentStatus.draft => t('Draft', 'मसुदा'),
    DocumentStatus.pendingApproval => t('Pending approval', 'मंजुरी प्रलंबित'),
    DocumentStatus.approved => t('Approved', 'मंजूर'),
    DocumentStatus.rejected => t('Rejected', 'नाकारले'),
    DocumentStatus.cancelled => t('Cancelled', 'रद्द'),
  };

  String voucherTypeLabel(VoucherType type) => switch (type) {
    VoucherType.receipt => t('Receipt', 'जमा'),
    VoucherType.payment => t('Payment', 'देयक'),
    VoucherType.expense => t('Expense', 'खर्च'),
  };

  String voucherStatusLabel(VoucherStatus status) => switch (status) {
    VoucherStatus.draft => t('Draft', 'मसुदा'),
    VoucherStatus.pendingApproval => t('Pending approval', 'मंजुरी प्रलंबित'),
    VoucherStatus.approved => t('Approved', 'मंजूर'),
    VoucherStatus.rejected => t('Rejected', 'नाकारले'),
    VoucherStatus.cancelled => t('Cancelled', 'रद्द'),
  };

  String accountTypeLabel(AccountType type) => switch (type) {
    AccountType.asset => t('Asset', 'मालमत्ता'),
    AccountType.liability => t('Liability', 'दायित्व'),
    AccountType.equity => t('Equity', 'भांडवल'),
    AccountType.income => t('Income', 'उत्पन्न'),
    AccountType.expense => t('Expense', 'खर्च'),
  };

  String partyKindLabel(PartyKind kind) => switch (kind) {
    PartyKind.customer => t('Customer', 'ग्राहक'),
    PartyKind.supplier => t('Supplier', 'पुरवठादार'),
  };

  String unitLabel(StockUnit unit) => switch (unit) {
    StockUnit.kg => t('KG', 'किलो'),
    StockUnit.pieces => t('Pieces', 'नग'),
    StockUnit.bags => t('Bags', 'गोणी'),
  };

  String paymentModeLabel(String mode) {
    final clean = mode.trim();
    if (clean.isEmpty) {
      return t('Not set', 'नमूद नाही');
    }
    return clean;
  }
}
