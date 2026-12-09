/// Built-in roles. Custom role names may be added server-side later, but these
/// three reflect the business users this ERP is designed for.
enum AppRole { owner, accountant, staff }

/// Granular actions checked by the UI and by database policies.
///
/// Role names are never used as the only authorization check. A server-side
/// permission check accompanies every financial write.
enum AppPermission {
  viewDashboard,
  manageCompany,
  manageUsers,
  manageMasters,
  viewStock,
  manageStock,
  createPurchase,
  approvePurchase,
  createSales,
  approveSales,
  managePayments,
  manageTreasury,
  manageExpenses,
  manageAccounting,
  viewFinancialReports,
  manageGst,
  manageApprovals,
  viewAuditLogs,
  manageBackups,
  manageSettings,
}

const Map<AppRole, Set<AppPermission>> _defaultPermissions =
    <AppRole, Set<AppPermission>>{
      AppRole.owner: <AppPermission>{
        AppPermission.viewDashboard,
        AppPermission.manageCompany,
        AppPermission.manageUsers,
        AppPermission.manageMasters,
        AppPermission.viewStock,
        AppPermission.manageStock,
        AppPermission.createPurchase,
        AppPermission.approvePurchase,
        AppPermission.createSales,
        AppPermission.approveSales,
        AppPermission.managePayments,
        AppPermission.manageTreasury,
        AppPermission.manageExpenses,
        AppPermission.manageAccounting,
        AppPermission.viewFinancialReports,
        AppPermission.manageGst,
        AppPermission.manageApprovals,
        AppPermission.viewAuditLogs,
        AppPermission.manageBackups,
        AppPermission.manageSettings,
      },
      AppRole.accountant: <AppPermission>{
        AppPermission.viewDashboard,
        AppPermission.manageMasters,
        AppPermission.viewStock,
        AppPermission.manageStock,
        AppPermission.createPurchase,
        AppPermission.createSales,
        AppPermission.managePayments,
        AppPermission.manageTreasury,
        AppPermission.manageExpenses,
        AppPermission.manageAccounting,
        AppPermission.viewFinancialReports,
        AppPermission.manageGst,
      },
      AppRole.staff: <AppPermission>{
        AppPermission.viewDashboard,
        AppPermission.manageMasters,
        AppPermission.viewStock,
        AppPermission.createPurchase,
        AppPermission.createSales,
        AppPermission.managePayments,
      },
    };

Set<AppPermission> permissionsFor(AppRole role) =>
    Set<AppPermission>.unmodifiable(_defaultPermissions[role]!);

bool roleCan(AppRole role, AppPermission permission) =>
    _defaultPermissions[role]!.contains(permission);
