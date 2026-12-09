import 'package:dry_coconut_erp/src/features/modules/data/module_catalogue.dart';
import 'package:dry_coconut_erp/src/localization/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catalogue contains thirty unique modules', () {
    expect(moduleCatalogue, hasLength(30));
    expect(moduleCatalogue.map((module) => module.id).toSet(), hasLength(30));
    expect(findModuleById('dashboard')?.phase, 1);
    expect(findModuleById('not_a_module'), isNull);
  });

  test('every catalogue module is delivered in the complete release', () {
    final available = moduleCatalogue.where((module) => module.isAvailable);
    expect(available, hasLength(moduleCatalogue.length));
    expect(
      moduleCatalogue.every(
        (module) => module.phase >= 1 && module.phase <= 10,
      ),
      isTrue,
    );
  });

  test('every module has English and Marathi name and description keys', () {
    const english = AppLocalizations(Locale('en'));
    const marathi = AppLocalizations(Locale('mr'));

    for (final module in moduleCatalogue) {
      expect(
        english.moduleName(module.id),
        isNot(module.id),
        reason: 'Missing English name for ${module.id}',
      );
      expect(
        marathi.moduleName(module.id),
        isNot(module.id),
        reason: 'Missing Marathi name for ${module.id}',
      );
      expect(
        english.moduleDescription(module.id),
        isNotEmpty,
        reason: 'Missing English description for ${module.id}',
      );
      expect(
        marathi.moduleDescription(module.id),
        isNotEmpty,
        reason: 'Missing Marathi description for ${module.id}',
      );
      expect(
        marathi.moduleDescription(module.id),
        isNot(english.moduleDescription(module.id)),
        reason: 'Marathi description duplicates English for ${module.id}',
      );
    }
  });

  test('navigation labels resolve in both languages', () {
    const english = AppLocalizations(Locale('en'));
    const marathi = AppLocalizations(Locale('mr'));

    expect(english.navDashboard, 'Dashboard');
    expect(marathi.navDashboard, 'डॅशबोर्ड');
    expect(english.phase(5), 'Phase 5');
    expect(marathi.phase(5), 'टप्पा 5');
    expect(marathi.isMarathi, isTrue);
    expect(english.isMarathi, isFalse);
  });
}
