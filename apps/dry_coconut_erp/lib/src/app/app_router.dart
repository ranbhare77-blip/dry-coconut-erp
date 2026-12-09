import 'package:erp_core/erp_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/accounting/presentation/accounting_page.dart';
import '../features/accounting/presentation/accounts_page.dart';
import '../features/accounting/presentation/journals_page.dart';
import '../features/accounting/presentation/ledger_page.dart';
import '../features/accounting/presentation/vouchers_page.dart';
import '../features/approvals/presentation/approvals_page.dart';
import '../features/audit/presentation/audit_page.dart';
import '../features/auth/application/session_controller.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/onboarding_page.dart';
import '../features/auth/presentation/splash_page.dart';
import '../features/backup/presentation/backup_page.dart';
import '../features/company/presentation/company_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/documents/presentation/document_detail_page.dart';
import '../features/documents/presentation/documents_page.dart';
import '../features/inventory/presentation/inventory_page.dart';
import '../features/modules/presentation/module_catalogue_page.dart';
import '../features/modules/presentation/module_detail_page.dart';
import '../features/parties/presentation/parties_page.dart';
import '../features/products/presentation/products_page.dart';
import '../features/reports/presentation/financial_years_page.dart';
import '../features/reports/presentation/gst_report_page.dart';
import '../features/reports/presentation/outstanding_page.dart';
import '../features/reports/presentation/profit_loss_pages.dart';
import '../features/reports/presentation/reports_hub_page.dart';
import '../features/reports/presentation/trial_balance_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/shell/presentation/app_shell.dart';
import '../features/users/presentation/users_page.dart';
import '../features/warehouses/presentation/warehouses_page.dart';
import 'not_found_page.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String onboarding = '/onboarding';

  static const String dashboard = '/dashboard';
  static const String modules = '/modules';
  static const String settings = '/settings';

  static const String purchases = '/purchases';
  static const String purchaseReturns = '/purchase-returns';
  static const String sales = '/sales';
  static const String saleReturns = '/sale-returns';

  static const String inventory = '/inventory';
  static const String products = '/products';
  static const String warehouses = '/warehouses';

  static const String customers = '/customers';
  static const String suppliers = '/suppliers';
  static const String companySettings = '/company';

  static const String accounting = '/accounting';
  static const String receipts = '/accounting/receipts';
  static const String payments = '/accounting/payments';
  static const String expenses = '/accounting/expenses';
  static const String journals = '/accounting/journals';
  static const String accounts = '/accounting/accounts';
  static const String approvals = '/approvals';

  static const String gst = '/gst';
  static const String reports = '/reports';
  static const String trialBalance = '/reports/trial-balance';
  static const String tradingAccount = '/reports/trading-account';
  static const String profitLoss = '/reports/profit-loss';
  static const String balanceSheet = '/reports/balance-sheet';
  static const String outstanding = '/reports/outstanding';
  static const String financialYears = '/reports/financial-years';

  static const String users = '/users';
  static const String audit = '/audit';
  static const String backup = '/backup';

  static String documentDetail(String documentId) => '/documents/$documentId';

  static String accountLedger(String accountId) =>
      '/accounting/ledger/$accountId';

  static String moduleDetail(String moduleId) => '/modules/$moduleId';

  /// Direct workspace route for a shipped catalogue module.
  static String? routeForModule(String moduleId) => switch (moduleId) {
    'dashboard' => dashboard,
    'users_roles' => users,
    'company' => companySettings,
    'customers' => customers,
    'suppliers' => suppliers,
    'products' => products,
    'purchases' => purchases,
    'sales' => sales,
    'purchase_returns' => purchaseReturns,
    'sales_returns' => saleReturns,
    'inventory' => inventory,
    'warehouses' => warehouses,
    'stock_adjustments' => inventory,
    'cash' => receipts,
    'bank' => receipts,
    'payments' => payments,
    'expenses' => expenses,
    'gst' => gst,
    'accounting' => accounting,
    'general_ledger' => accounts,
    'approvals' => approvals,
    'trial_balance' => trialBalance,
    'trading_account' => tradingAccount,
    'profit_loss' => profitLoss,
    'balance_sheet' => balanceSheet,
    'outstanding' => outstanding,
    'financial_years' => financialYears,
    'audit_logs' => audit,
    'backup' => backup,
    'reports' => reports,
    _ => null,
  };
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _SessionRefresh(ref);
  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionControllerProvider);
      final path = state.uri.path;
      final value = session.valueOrNull;
      final isAuthRoute =
          path == AppRoutes.splash ||
          path == AppRoutes.login ||
          path == AppRoutes.onboarding;
      if (value == null) {
        return path == AppRoutes.splash ? null : AppRoutes.splash;
      }
      if (value.needsOwner) {
        return path == AppRoutes.onboarding ? null : AppRoutes.onboarding;
      }
      if (value.isSignedIn) {
        return isAuthRoute ? AppRoutes.dashboard : null;
      }
      return path == AppRoutes.login ? null : AppRoutes.login;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: <RouteBase>[
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: AppRoutes.modules,
            builder: (context, state) => const ModuleCataloguePage(),
          ),
          GoRoute(
            path: '/modules/:moduleId',
            builder: (context, state) => ModuleDetailPage(
              moduleId: state.pathParameters['moduleId'] ?? '',
            ),
          ),
          GoRoute(
            path: AppRoutes.purchases,
            builder: (context, state) =>
                const DocumentsPage(type: DocumentType.purchase),
          ),
          GoRoute(
            path: AppRoutes.purchaseReturns,
            builder: (context, state) =>
                const DocumentsPage(type: DocumentType.purchaseReturn),
          ),
          GoRoute(
            path: AppRoutes.sales,
            builder: (context, state) =>
                const DocumentsPage(type: DocumentType.sale),
          ),
          GoRoute(
            path: AppRoutes.saleReturns,
            builder: (context, state) =>
                const DocumentsPage(type: DocumentType.saleReturn),
          ),
          GoRoute(
            path: '/documents/:documentId',
            builder: (context, state) => DocumentDetailPage(
              documentId: state.pathParameters['documentId'] ?? '',
            ),
          ),
          GoRoute(
            path: AppRoutes.inventory,
            builder: (context, state) => const InventoryPage(),
          ),
          GoRoute(
            path: AppRoutes.products,
            builder: (context, state) => const ProductsPage(),
          ),
          GoRoute(
            path: AppRoutes.warehouses,
            builder: (context, state) => const WarehousesPage(),
          ),
          GoRoute(
            path: AppRoutes.customers,
            builder: (context, state) =>
                const PartiesPage(kind: PartyKind.customer),
          ),
          GoRoute(
            path: AppRoutes.suppliers,
            builder: (context, state) =>
                const PartiesPage(kind: PartyKind.supplier),
          ),
          GoRoute(
            path: AppRoutes.companySettings,
            builder: (context, state) => const CompanyPage(),
          ),
          GoRoute(
            path: AppRoutes.accounting,
            builder: (context, state) => const AccountingPage(),
          ),
          GoRoute(
            path: AppRoutes.receipts,
            builder: (context, state) =>
                const VouchersPage(type: VoucherType.receipt),
          ),
          GoRoute(
            path: AppRoutes.payments,
            builder: (context, state) =>
                const VouchersPage(type: VoucherType.payment),
          ),
          GoRoute(
            path: AppRoutes.expenses,
            builder: (context, state) =>
                const VouchersPage(type: VoucherType.expense),
          ),
          GoRoute(
            path: AppRoutes.journals,
            builder: (context, state) => const JournalsPage(),
          ),
          GoRoute(
            path: AppRoutes.accounts,
            builder: (context, state) => const AccountsPage(),
          ),
          GoRoute(
            path: '/accounting/ledger/:accountId',
            builder: (context, state) => AccountLedgerPage(
              accountId: state.pathParameters['accountId'] ?? '',
            ),
          ),
          GoRoute(
            path: AppRoutes.approvals,
            builder: (context, state) => const ApprovalsPage(),
          ),
          GoRoute(
            path: AppRoutes.gst,
            builder: (context, state) => const GstReportPage(),
          ),
          GoRoute(
            path: AppRoutes.reports,
            builder: (context, state) => const ReportsHubPage(),
          ),
          GoRoute(
            path: AppRoutes.trialBalance,
            builder: (context, state) => const TrialBalancePage(),
          ),
          GoRoute(
            path: AppRoutes.tradingAccount,
            builder: (context, state) => const TradingAccountPage(),
          ),
          GoRoute(
            path: AppRoutes.profitLoss,
            builder: (context, state) => const ProfitLossPage(),
          ),
          GoRoute(
            path: AppRoutes.balanceSheet,
            builder: (context, state) => const BalanceSheetPage(),
          ),
          GoRoute(
            path: AppRoutes.outstanding,
            builder: (context, state) => const OutstandingPage(),
          ),
          GoRoute(
            path: AppRoutes.financialYears,
            builder: (context, state) => const FinancialYearsPage(),
          ),
          GoRoute(
            path: AppRoutes.users,
            builder: (context, state) => const UsersPage(),
          ),
          GoRoute(
            path: AppRoutes.audit,
            builder: (context, state) => const AuditPage(),
          ),
          GoRoute(
            path: AppRoutes.backup,
            builder: (context, state) => const BackupPage(),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => AppShell(
      location: state.uri.path,
      child: NotFoundPage(location: state.uri.toString()),
    ),
  );
  ref.onDispose(() {
    refresh.dispose();
    router.dispose();
  });
  return router;
});

class _SessionRefresh extends ChangeNotifier {
  _SessionRefresh(Ref ref) {
    ref.listen<AsyncValue<SessionState>>(sessionControllerProvider, (
      previous,
      next,
    ) {
      if (previous?.valueOrNull != next.valueOrNull) {
        notifyListeners();
      }
    });
  }
}
