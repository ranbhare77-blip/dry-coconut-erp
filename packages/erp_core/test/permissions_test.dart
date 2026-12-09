import 'package:erp_core/erp_core.dart';
import 'package:test/test.dart';

void main() {
  group('Role permissions', () {
    test('owner has every permission', () {
      expect(permissionsFor(AppRole.owner), AppPermission.values.toSet());
      for (final permission in AppPermission.values) {
        expect(roleCan(AppRole.owner, permission), isTrue);
      }
    });

    test('accountant can run the books but not administer the company', () {
      expect(
        roleCan(AppRole.accountant, AppPermission.manageAccounting),
        isTrue,
      );
      expect(
        roleCan(AppRole.accountant, AppPermission.viewFinancialReports),
        isTrue,
      );
      expect(roleCan(AppRole.accountant, AppPermission.manageGst), isTrue);
      expect(roleCan(AppRole.accountant, AppPermission.manageUsers), isFalse);
      expect(roleCan(AppRole.accountant, AppPermission.manageBackups), isFalse);
      expect(
        roleCan(AppRole.accountant, AppPermission.manageSettings),
        isFalse,
      );
    });

    test('staff is restricted to day-to-day entry', () {
      expect(roleCan(AppRole.staff, AppPermission.createSales), isTrue);
      expect(roleCan(AppRole.staff, AppPermission.createPurchase), isTrue);
      expect(roleCan(AppRole.staff, AppPermission.managePayments), isTrue);
      expect(roleCan(AppRole.staff, AppPermission.manageAccounting), isFalse);
      expect(
        roleCan(AppRole.staff, AppPermission.viewFinancialReports),
        isFalse,
      );
      expect(roleCan(AppRole.staff, AppPermission.approveSales), isFalse);
    });

    test('returned permission sets cannot be mutated', () {
      expect(
        () => permissionsFor(AppRole.staff).add(AppPermission.manageBackups),
        throwsUnsupportedError,
      );
    });
  });
}
