import '../domain/erp_module.dart';

/// The complete thirty-module roadmap for the trading ERP.
///
/// Order is delivery order: phase, then functional grouping. Phase 2 is
/// infrastructure (database and repository implementations) and therefore has
/// no user-facing module entry.
const List<ErpModule> moduleCatalogue = <ErpModule>[
  ErpModule(id: 'dashboard', phase: 1),
  ErpModule(id: 'users_roles', phase: 3),
  ErpModule(id: 'company', phase: 4),
  ErpModule(id: 'customers', phase: 4),
  ErpModule(id: 'suppliers', phase: 4),
  ErpModule(id: 'products', phase: 4),
  ErpModule(id: 'purchases', phase: 5),
  ErpModule(id: 'sales', phase: 5),
  ErpModule(id: 'purchase_returns', phase: 5),
  ErpModule(id: 'sales_returns', phase: 5),
  ErpModule(id: 'inventory', phase: 6),
  ErpModule(id: 'warehouses', phase: 6),
  ErpModule(id: 'stock_adjustments', phase: 6),
  ErpModule(id: 'cash', phase: 7),
  ErpModule(id: 'bank', phase: 7),
  ErpModule(id: 'payments', phase: 7),
  ErpModule(id: 'expenses', phase: 7),
  ErpModule(id: 'gst', phase: 7),
  ErpModule(id: 'accounting', phase: 8),
  ErpModule(id: 'general_ledger', phase: 8),
  ErpModule(id: 'approvals', phase: 8),
  ErpModule(id: 'trial_balance', phase: 9),
  ErpModule(id: 'trading_account', phase: 9),
  ErpModule(id: 'profit_loss', phase: 9),
  ErpModule(id: 'balance_sheet', phase: 9),
  ErpModule(id: 'outstanding', phase: 9),
  ErpModule(id: 'financial_years', phase: 9),
  ErpModule(id: 'audit_logs', phase: 10),
  ErpModule(id: 'backup', phase: 10),
  ErpModule(id: 'reports', phase: 10),
];

ErpModule? findModuleById(String id) {
  for (final module in moduleCatalogue) {
    if (module.id == id) {
      return module;
    }
  }
  return null;
}
