import 'package:flutter/material.dart';

/// Icons are presentation concerns, so the catalogue model stays pure data.
IconData iconForModule(String id) {
  return switch (id) {
    'dashboard' => Icons.space_dashboard_outlined,
    'company' => Icons.business_outlined,
    'customers' => Icons.people_alt_outlined,
    'suppliers' => Icons.local_shipping_outlined,
    'products' => Icons.inventory_2_outlined,
    'purchases' => Icons.shopping_cart_outlined,
    'sales' => Icons.receipt_long_outlined,
    'purchase_returns' => Icons.undo_rounded,
    'sales_returns' => Icons.redo_rounded,
    'inventory' => Icons.inventory_outlined,
    'warehouses' => Icons.home_work_outlined,
    'stock_adjustments' => Icons.tune_rounded,
    'cash' => Icons.payments_outlined,
    'bank' => Icons.account_balance_outlined,
    'payments' => Icons.currency_rupee_rounded,
    'expenses' => Icons.receipt_outlined,
    'gst' => Icons.percent_rounded,
    'accounting' => Icons.menu_book_outlined,
    'general_ledger' => Icons.list_alt_rounded,
    'trial_balance' => Icons.balance_rounded,
    'trading_account' => Icons.storefront_outlined,
    'profit_loss' => Icons.trending_up_rounded,
    'balance_sheet' => Icons.account_balance_wallet_outlined,
    'outstanding' => Icons.hourglass_bottom_rounded,
    'financial_years' => Icons.event_note_outlined,
    'users_roles' => Icons.admin_panel_settings_outlined,
    'approvals' => Icons.fact_check_outlined,
    'audit_logs' => Icons.history_rounded,
    'backup' => Icons.backup_outlined,
    'reports' => Icons.analytics_outlined,
    _ => Icons.widgets_outlined,
  };
}
