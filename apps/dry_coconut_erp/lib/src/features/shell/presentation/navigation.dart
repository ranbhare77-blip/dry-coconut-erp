import 'package:flutter/material.dart';

import '../../../localization/app_localizations.dart';

/// Sidebar and mobile navigation destinations.
enum NavDestination {
  dashboard,
  modules,
  purchases,
  sales,
  inventory,
  customers,
  suppliers,
  accounting,
  approvals,
  gst,
  reports,
  settings;

  String get path => switch (this) {
    NavDestination.dashboard => '/dashboard',
    NavDestination.modules => '/modules',
    NavDestination.purchases => '/purchases',
    NavDestination.sales => '/sales',
    NavDestination.inventory => '/inventory',
    NavDestination.customers => '/customers',
    NavDestination.suppliers => '/suppliers',
    NavDestination.accounting => '/accounting',
    NavDestination.approvals => '/approvals',
    NavDestination.gst => '/gst',
    NavDestination.reports => '/reports',
    NavDestination.settings => '/settings',
  };

  IconData get icon => switch (this) {
    NavDestination.dashboard => Icons.space_dashboard_outlined,
    NavDestination.modules => Icons.grid_view_rounded,
    NavDestination.purchases => Icons.shopping_cart_outlined,
    NavDestination.sales => Icons.receipt_long_outlined,
    NavDestination.inventory => Icons.inventory_2_outlined,
    NavDestination.customers => Icons.people_alt_outlined,
    NavDestination.suppliers => Icons.local_shipping_outlined,
    NavDestination.accounting => Icons.account_balance_outlined,
    NavDestination.approvals => Icons.fact_check_outlined,
    NavDestination.gst => Icons.percent_rounded,
    NavDestination.reports => Icons.analytics_outlined,
    NavDestination.settings => Icons.tune_rounded,
  };

  IconData get selectedIcon => switch (this) {
    NavDestination.dashboard => Icons.space_dashboard_rounded,
    NavDestination.modules => Icons.grid_view_rounded,
    NavDestination.purchases => Icons.shopping_cart_rounded,
    NavDestination.sales => Icons.receipt_long_rounded,
    NavDestination.inventory => Icons.inventory_2_rounded,
    NavDestination.customers => Icons.people_alt_rounded,
    NavDestination.suppliers => Icons.local_shipping_rounded,
    NavDestination.accounting => Icons.account_balance_rounded,
    NavDestination.approvals => Icons.fact_check_rounded,
    NavDestination.gst => Icons.percent_rounded,
    NavDestination.reports => Icons.analytics_rounded,
    NavDestination.settings => Icons.tune_rounded,
  };

  String label(AppLocalizations l10n) => switch (this) {
    NavDestination.dashboard => l10n.navDashboard,
    NavDestination.modules => l10n.navModules,
    NavDestination.purchases => l10n.navPurchases,
    NavDestination.sales => l10n.navSales,
    NavDestination.inventory => l10n.navInventory,
    NavDestination.customers => l10n.navCustomers,
    NavDestination.suppliers => l10n.navSuppliers,
    NavDestination.accounting => l10n.navAccounting,
    NavDestination.approvals => l10n.t('Approvals', 'मंजुरी'),
    NavDestination.gst => l10n.navGst,
    NavDestination.reports => l10n.navReports,
    NavDestination.settings => l10n.navSettings,
  };

  /// Compact label for narrow bottom navigation bars.
  String shortLabel(AppLocalizations l10n) => switch (this) {
    NavDestination.modules => l10n.navModulesShort,
    _ => label(l10n),
  };

  static const List<NavDestination> operations = <NavDestination>[
    NavDestination.purchases,
    NavDestination.sales,
    NavDestination.inventory,
    NavDestination.customers,
    NavDestination.suppliers,
  ];

  static const List<NavDestination> finance = <NavDestination>[
    NavDestination.accounting,
    NavDestination.approvals,
    NavDestination.gst,
    NavDestination.reports,
  ];

  static const List<NavDestination> mobile = <NavDestination>[
    NavDestination.dashboard,
    NavDestination.modules,
    NavDestination.sales,
    NavDestination.inventory,
    NavDestination.settings,
  ];
}

/// Resolves the active destination for a GoRouter location.
NavDestination? destinationForLocation(String location) {
  if (location == '/dashboard') {
    return NavDestination.dashboard;
  }
  if (location == '/modules' || location.startsWith('/modules/')) {
    return NavDestination.modules;
  }
  if (location == '/purchases' || location.startsWith('/purchase-returns')) {
    return NavDestination.purchases;
  }
  if (location == '/sales' || location.startsWith('/sale-returns')) {
    return NavDestination.sales;
  }
  if (location == '/inventory') {
    return NavDestination.inventory;
  }
  if (location == '/customers') {
    return NavDestination.customers;
  }
  if (location == '/suppliers') {
    return NavDestination.suppliers;
  }
  if (location == '/accounting' || location.startsWith('/accounting/')) {
    return NavDestination.accounting;
  }
  if (location == '/approvals') {
    return NavDestination.approvals;
  }
  if (location == '/gst') {
    return NavDestination.gst;
  }
  if (location == '/reports' || location.startsWith('/reports/')) {
    return NavDestination.reports;
  }
  if (location.startsWith('/settings') ||
      location.startsWith('/users') ||
      location.startsWith('/audit') ||
      location.startsWith('/backup') ||
      location.startsWith('/company') ||
      location.startsWith('/products') ||
      location.startsWith('/warehouses')) {
    return NavDestination.settings;
  }
  return null;
}
