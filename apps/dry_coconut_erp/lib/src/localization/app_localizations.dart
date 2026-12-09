import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Hand-written English and Marathi strings for the Phase 1 shell.
///
/// A single set of typed getters keeps both languages in sync: every getter
/// chooses English or Marathi with [_pick], so a missing translation cannot
/// silently fall back to another language.
final class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('mr'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    final localizations = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    assert(localizations != null, 'AppLocalizations was not installed.');
    return localizations!;
  }

  bool get isMarathi => locale.languageCode == 'mr';

  String _pick(String english, String marathi) => isMarathi ? marathi : english;

  /// Bilingual helper for page-specific copy.
  ///
  /// Typed getters remain the default for shared shell strings; this keeps
  /// long module forms readable without duplicating hundreds of one-off keys.
  String t(String english, String marathi) => _pick(english, marathi);

  String get appName => _pick('Dry Coconut ERP', 'ड्राय कॉकणट ईआरपी');

  String get appTagline =>
      _pick('Trading & accounting workspace', 'व्यापार आणि हिशोब कार्यक्षेत्र');

  String phase(int number) => _pick('Phase $number', 'टप्पा $number');

  String plannedForPhase(int number) =>
      _pick('Planned for Phase $number', 'टप्पा $number मध्ये नियोजित');

  // Common ------------------------------------------------------------------

  String get commonCancel => _pick('Cancel', 'रद्द करा');
  String get commonClose => _pick('Close', 'बंद करा');
  String get commonBack => _pick('Back', 'मागे');
  String get commonRetry => _pick('Try again', 'पुन्हा प्रयत्न करा');
  String get commonReset => _pick('Reset', 'रीसेट करा');
  String get commonCopyDetails => _pick('Copy details', 'तपशील कॉपी करा');
  String get commonCopied => _pick('Copied', 'कॉपी झाले');
  String get commonAvailable => _pick('Available', 'उपलब्ध');
  String get commonPlanned => _pick('Planned', 'नियोजित');
  String get commonAll => _pick('All', 'सर्व');

  // Navigation --------------------------------------------------------------

  String get navDashboard => _pick('Dashboard', 'डॅशबोर्ड');
  String get navModules => _pick('Module catalogue', 'मॉड्यूल कॅटलॉग');
  String get navModulesShort => _pick('Modules', 'मॉड्यूल्स');
  String get navPurchases => _pick('Purchases', 'खरेदी');
  String get navSales => _pick('Sales', 'विक्री');
  String get navInventory => _pick('Inventory', 'साठा');
  String get navCustomers => _pick('Customers', 'ग्राहक');
  String get navSuppliers => _pick('Suppliers', 'पुरवठादार');
  String get navAccounting => _pick('Accounting', 'हिशोब');
  String get navGst => _pick('GST', 'जीएसटी');
  String get navReports => _pick('Reports', 'अहवाल');
  String get navSettings => _pick('Settings', 'सेटिंग्ज');
  String get navGroupWorkspace => _pick('Workspace', 'कार्यक्षेत्र');
  String get navGroupOperations => _pick('Operations', 'परिचालन');
  String get navGroupFinance => _pick('Finance', 'वित्त');

  // Shell -------------------------------------------------------------------

  String get shellSearchHint =>
      _pick('Search modules and actions', 'मॉड्यूल्स आणि कृती शोधा');
  String get shellSearchTooltip =>
      _pick('Open command palette', 'कमांड पॅलेट उघडा');
  String get shellPhaseBadge =>
      _pick('Complete ERP · v1.0', 'संपूर्ण ईआरपी · v1.0');
  String get shellLocalWorkspace =>
      _pick('Local workspace', 'स्थानिक कार्यक्षेत्र');
  String get shellLanguage => _pick('Language', 'भाषा');
  String get shellSwitchToLight =>
      _pick('Switch to light theme', 'लाइट थीम वापरा');
  String get shellSwitchToDark =>
      _pick('Switch to dark theme', 'डार्क थीम वापरा');
  String get shellPrimaryNavigation =>
      _pick('Primary navigation', 'मुख्य नेव्हिगेशन');
  String get shellVersion => _pick('Version', 'आवृत्ती');

  // Command palette ---------------------------------------------------------

  String get paletteTitle => _pick('Command palette', 'कमांड पॅलेट');
  String get paletteHint => _pick(
    'Search modules, pages and actions',
    'मॉड्यूल्स, पृष्ठे आणि कृती शोधा',
  );
  String get palettePages => _pick('Pages', 'पृष्ठे');
  String get paletteModules => _pick('Modules', 'मॉड्यूल्स');
  String get paletteActions => _pick('Actions', 'कृती');
  String get paletteToggleTheme =>
      _pick('Toggle light / dark theme', 'लाइट / डार्क थीम बदला');
  String paletteSwitchLanguage(String language) =>
      _pick('Switch language to $language', 'भाषा बदला — $language');
  String get paletteNoResults => _pick(
    'Nothing found. Try a module name or action.',
    'काहीही सापडले नाही. मॉड्यूलचे नाव किंवा कृती शोधा.',
  );
  String get paletteFooter => _pick(
    'Enter to open · Esc to close',
    'उघडण्यासाठी Enter · बंद करण्यासाठी Esc',
  );

  // Dashboard ---------------------------------------------------------------

  String get dashboardEyebrow =>
      _pick('Operations overview', 'कार्यांचा आढावा');
  String get dashboardTitle => _pick('Business overview', 'व्यवसायाचा आढावा');
  String get dashboardSubtitle => _pick(
    'Phase 2 establishes the local data foundation. Live figures appear '
        'here after posting begins in a later phase.',
    'टप्पा 2 स्थानिक डेटा पाया तयार करतो. पुढील टप्प्यात नोंदी सुरू झाल्यावर '
        'येथे प्रत्यक्ष आकडे दिसतील.',
  );
  String get dashboardHeroEyebrow =>
      _pick('Dry coconut wholesale', 'ड्राय कॉकणट घाऊक व्यापार');
  String get dashboardHeroTitle => _pick(
    'A precise trading ledger, built around your business.',
    'तुमच्या व्यवसायासाठी अचूक व्यापारी हिशोब.',
  );
  String get dashboardHeroBody => _pick(
    'KG, pieces and bags are recorded independently. No fixed '
        'kilogram-to-piece conversion is ever assumed.',
    'किलो, नग आणि पोती स्वतंत्रपणे नोंदवली जातात. किलो-ते-नग सक्तीचे '
        'रूपांतरण कधीही गृहीत धरले जात नाही.',
  );
  String get dashboardUnitKg => _pick('KG', 'किलो');
  String get dashboardUnitPieces => _pick('Pieces', 'नग');
  String get dashboardUnitBags => _pick('Bags', 'पोती');
  String get dashboardFinancialYear => _pick('Financial year', 'आर्थिक वर्ष');
  String get dashboardDataState => _pick('Data state', 'डेटा स्थिती');
  String get dashboardNoActivity =>
      _pick('No posted activity', 'अद्याप नोंदी नाहीत');

  String get dashboardKpiTodaySales => _pick("Today's sales", 'आजची विक्री');
  String get dashboardKpiMonthPurchases =>
      _pick('Purchases this month', 'या महिन्याची खरेदी');
  String get dashboardKpiStockValue => _pick('Inventory value', 'साठा मूल्य');
  String get dashboardKpiReceivables => _pick('Receivables', 'वसुली बाकी');
  String get dashboardKpiPayables => _pick('Payables', 'देय बाकी');
  String get dashboardKpiCashBank => _pick('Cash & bank', 'रोख आणि बँक');

  String get dashboardChecklistTitle =>
      _pick('Phase 2 verification', 'टप्पा 2 पडताळणी');
  String get dashboardChecklistSubtitle => _pick(
    'Local database items completed in this delivery.',
    'या डिलिव्हरीमध्ये पूर्ण झालेले स्थानिक डेटाबेस मुद्दे.',
  );
  String checklistProgress(int done, int total) =>
      _pick('$done of $total complete', '$total पैकी $done पूर्ण');
  String get dashboardChecklistOne => _pick(
    'Versioned SQLite database with forward-only migrations',
    'फक्त-पुढे जाणाऱ्या मायग्रेशन्ससह आवृत्तीबद्ध SQLite डेटाबेस',
  );
  String get dashboardChecklistTwo => _pick(
    'Safety backup taken before every schema upgrade',
    'प्रत्येक स्कीमा अपग्रेडपूर्वी सुरक्षा बॅकअप',
  );
  String get dashboardChecklistThree => _pick(
    'Repository implementations behind domain contracts',
    'डोमेन करारांमागे रिपॉझिटरी अंमलबजावणी',
  );
  String get dashboardChecklistFour => _pick(
    'Data-preserving reopen and migration tests',
    'डेटा टिकवणाऱ्या पुनर्उघडणी आणि मायग्रेशन चाचण्या',
  );
  String get dashboardChecklistFive => _pick(
    'On-device integrity diagnostics in English and Marathi',
    'इंग्रजी आणि मराठीत उपकरणावरील अखंडता निदान',
  );

  String get dashboardRoadmapTitle => _pick('What comes next', 'पुढे काय');
  String get dashboardRoadmapSubtitle => _pick(
    'Each phase ships complete, tested functionality before the next '
        'begins.',
    'प्रत्येक टप्पा पूर्ण आणि चाचणी केलेली कार्यक्षमता देतो, तेव्हाच पुढील '
        'टप्पा सुरू होतो.',
  );
  String get dashboardRoadmapPhase3Title =>
      _pick('Identity, roles & approvals', 'ओळख, भूमिका आणि मंजुरी');
  String get dashboardRoadmapPhase3Body => _pick(
    'Owner, accountant and staff sign-in with permission checks on every '
        'financial action.',
    'प्रत्येक आर्थिक कृतीवर परवानगी तपासणीसह मालक, अकाउंटंट आणि स्टाफ '
        'साइन-इन.',
  );
  String get dashboardRoadmapPhase4Title =>
      _pick('Company & master data', 'कंपनी आणि मास्टर डेटा');
  String get dashboardRoadmapPhase4Body => _pick(
    'Company profile, GSTIN, customers, suppliers and coconut product '
        'grades.',
    'कंपनी प्रोफाइल, जीएसटीआयएन, ग्राहक, पुरवठादार आणि कॉकणट उत्पादन '
        'ग्रेड.',
  );
  String get dashboardRoadmapPhase5Title =>
      _pick('Purchase and sales cycle', 'खरेदी आणि विक्री चक्र');
  String get dashboardRoadmapPhase5Body => _pick(
    'Invoices, returns, batch stock movement and outstanding tracking.',
    'बीजके, परतावे, बॅचनिहाय साठा हालचाल आणि बाकी नोंद.',
  );
  String get dashboardRoadmapPhase6Title =>
      _pick('Inventory & warehouses', 'साठा आणि गोदामे');
  String get dashboardRoadmapPhase6Body => _pick(
    'Weighted-average stock across KG, pieces and bags, with godown '
        'transfers and audited adjustments.',
    'किलो, नग आणि पोतींसाठी भारित सरासरी साठा, गोदाम बदली आणि ऑडिट केलेले '
        'समायोजन.',
  );

  String get dashboardWorkspaceTitle =>
      _pick('This workspace', 'हे कार्यक्षेत्र');
  String get dashboardWorkspacePlatform => _pick('Platform', 'प्लॅटफॉर्म');
  String get dashboardWorkspaceStorage => _pick('Storage', 'साठवण');
  String get dashboardWorkspaceStorageValue =>
      _pick('On-device SQLite', 'उपकरणावरील SQLite');
  String get dashboardWorkspaceData =>
      _pick('Operational data', 'व्यवहार डेटा');
  String get dashboardWorkspaceDataValue =>
      _pick('No business records yet', 'अजून व्यवसाय नोंदी नाहीत');
  String get dashboardWorkspaceSync => _pick('Cloud sync', 'क्लाउड सिंक');
  String get dashboardWorkspaceSyncValue =>
      _pick('Not configured', 'कॉन्फिगर केलेले नाही');
  String get dashboardExploreModules =>
      _pick('Explore modules', 'मॉड्यूल्स पहा');
  String get dashboardOpenSettings => _pick('Preferences', 'प्राधान्ये');

  // Module catalogue --------------------------------------------------------

  String get modulesEyebrow => _pick('Architecture map', 'रचना नकाशा');
  String get modulesTitle => _pick('Module catalogue', 'मॉड्यूल कॅटलॉग');
  String get modulesSubtitle => _pick(
    'Thirty modules, sequenced so each layer is complete before the next.',
    'तीस मॉड्यूल्स, प्रत्येक स्तर पूर्ण झाल्यावर पुढील स्तर येईल अशा क्रमाने.',
  );
  String get modulesSearchHint => _pick(
    'Search by module name or purpose',
    'मॉड्यूलचे नाव किंवा उद्देश शोधा',
  );
  String get modulesFilterAll => commonAll;
  String get modulesFilterAvailable => commonAvailable;
  String get modulesFilterPlanned => commonPlanned;
  String get modulesEmptyTitle =>
      _pick('No modules match', 'जुळणारे मॉड्यूल नाही');
  String get modulesEmptyBody => _pick(
    'Try a different search term or filter.',
    'वेगळा शोध शब्द किंवा फिल्टर वापरून पहा.',
  );
  String get modulesNote => _pick(
    'Only the dashboard is live. Every other card opens an honest delivery '
        'plan.',
    'फक्त डॅशबोर्ड सक्रिय आहे. इतर प्रत्येक कार्ड प्रामाणिक अंमलबजावणी योजना '
        'उघडते.',
  );
  String moduleCount(int shown, int total) =>
      _pick('$shown of $total modules', '$total पैकी $shown मॉड्यूल्स');

  // Module detail -----------------------------------------------------------

  String get moduleDetailEyebrow => _pick('Module plan', 'मॉड्यूल योजना');
  String get moduleDetailStatusLabel => _pick('Status', 'स्थिती');
  String get moduleDetailPhaseLabel =>
      _pick('Delivery phase', 'अंमलबजावणी टप्पा');
  String get moduleDetailIdLabel => _pick('Module ID', 'मॉड्यूल आयडी');
  String get moduleDetailAvailableNow => _pick('Available now', 'आता उपलब्ध');
  String get moduleDetailAvailableNote => _pick(
    'This module is live. Operational figures stay at zero until '
        'transactional modules arrive.',
    'हे मॉड्यूल सक्रिय आहे. व्यवहार मॉड्यूल्स येईपर्यंत प्रत्यक्ष आकडे '
        'शून्य राहतील.',
  );
  String moduleDetailPhaseNote(int number) => _pick(
    'This module is scheduled for Phase $number. It ships only with '
        'database migrations, validation, automated tests and permission '
        'checks.',
    'हे मॉड्यूल टप्पा $number मध्ये नियोजित आहे. डेटाबेस मायग्रेशन्स, '
        'व्हॅलिडेशन, स्वयंचलित चाचण्या आणि परवानगी तपासणीसहच ते उपलब्ध होईल.',
  );
  String get moduleDetailDeliveryTitle =>
      _pick('Delivered with every module', 'प्रत्येक मॉड्यूलसह दिले जाईल');
  String get moduleDetailDeliveryMigrations => _pick(
    'Database migration and rollback plan',
    'डेटाबेस मायग्रेशन आणि रोलबॅक योजना',
  );
  String get moduleDetailDeliveryTests =>
      _pick('Unit and integration tests', 'युनिट आणि इंटिग्रेशन चाचण्या');
  String get moduleDetailDeliveryPermissions =>
      _pick('Role and permission enforcement', 'भूमिका व परवानगी अंमलबजावणी');
  String get moduleDetailDeliveryBilingual => _pick(
    'English and Marathi interface copy',
    'इंग्रजी आणि मराठी इंटरफेस मजकूर',
  );
  String get moduleDetailBackToCatalogue =>
      _pick('Back to catalogue', 'कॅटलॉगकडे परत');
  String get moduleDetailOpenDashboard =>
      _pick('Open dashboard', 'डॅशबोर्ड उघडा');
  String get moduleDetailNotFoundTitle =>
      _pick('Module not found', 'मॉड्यूल सापडले नाही');
  String get moduleDetailNotFoundBody => _pick(
    'This module ID is not part of the catalogue.',
    'हा मॉड्यूल आयडी कॅटलॉगचा भाग नाही.',
  );

  // Settings ----------------------------------------------------------------

  String get settingsEyebrow => _pick('Workspace', 'कार्यक्षेत्र');
  String get settingsTitle => _pick('Settings', 'सेटिंग्ज');
  String get settingsSubtitle => _pick(
    'Appearance, language, local database health and device details. '
        'Preferences and business records stay on this device.',
    'स्वरूप, भाषा, स्थानिक डेटाबेस आरोग्य आणि उपकरण तपशील. प्राधान्ये व '
        'व्यवसाय नोंदी या उपकरणावरच राहतात.',
  );
  String get settingsAppearanceTitle => _pick('Appearance', 'स्वरूप');
  String get settingsAppearanceBody => _pick(
    'Choose how the ERP looks. System follows the Windows or Android '
        'appearance.',
    'ईआरपी कसा दिसावा ते निवडा. सिस्टम विंडोज किंवा अँड्रॉइडचे स्वरूप '
        'अनुसरते.',
  );
  String get settingsThemeSystem => _pick('System', 'सिस्टम');
  String get settingsThemeLight => _pick('Light', 'लाइट');
  String get settingsThemeDark => _pick('Dark', 'डार्क');
  String get settingsLanguageTitle => _pick('Language', 'भाषा');
  String get settingsLanguageBody => _pick(
    'Interface language. Financial formats and amounts do not change.',
    'इंटरफेस भाषा. आर्थिक स्वरूप आणि रकमा बदलत नाहीत.',
  );
  String get settingsLanguageEnglish => 'English';
  String get settingsLanguageMarathi => 'मराठी';
  String get settingsLanguageEnglishHint =>
      _pick('English interface', 'इंग्रजी इंटरफेस');
  String get settingsLanguageMarathiHint =>
      _pick('Marathi interface', 'मराठी इंटरफेस');
  String get settingsWorkspaceTitle => _pick('This device', 'हे उपकरण');
  String get settingsWorkspaceBody => _pick(
    'Read-only support details for this workspace.',
    'या कार्यक्षेत्राचे फक्त-वाचन सहाय्य तपशील.',
  );
  String get settingsVersionLabel => _pick('App version', 'अ‍ॅप आवृत्ती');
  String get settingsPlatformLabel => _pick('Platform', 'प्लॅटफॉर्म');
  String get settingsStorageTitle => _pick('Local database', 'स्थानिक डेटाबेस');
  String get settingsStorageBody => _pick(
    'SQLite stores this workspace on the device. Business data stays '
        'offline and is never uploaded.',
    'SQLite हे कार्यक्षेत्र उपकरणावर साठवते. व्यवसाय डेटा ऑफलाइन राहतो आणि '
        'कधीही अपलोड होत नाही.',
  );
  String get settingsStorageHealthy => _pick('Healthy', 'निरोगी');
  String get settingsStorageAttention =>
      _pick('Needs attention', 'लक्ष आवश्यक');
  String get settingsStorageSchema => _pick('Schema version', 'स्कीमा आवृत्ती');
  String get settingsStorageEngine => _pick('SQLite engine', 'SQLite इंजिन');
  String get settingsStorageSize => _pick('Database size', 'डेटाबेस आकार');
  String get settingsStorageInstallation =>
      _pick('Installation ID', 'इंस्टॉलेशन आयडी');
  String get settingsStorageCreated => _pick('Created', 'तयार झाले');
  String get settingsStorageLastOpened => _pick('Last opened', 'शेवटी उघडले');
  String get settingsStorageIntegrity => _pick('Integrity', 'अखंडता');
  String get settingsStorageQuickPassed =>
      _pick('Quick check passed', 'झटपट तपासणी यशस्वी');
  String get settingsStorageFullPassed =>
      _pick('Full check passed', 'संपूर्ण तपासणी यशस्वी');
  String get settingsStorageFailed =>
      _pick('Integrity check found issues', 'अखंडता तपासणीत समस्या आढळल्या');
  String get settingsStorageVerify =>
      _pick('Run full integrity check', 'संपूर्ण अखंडता तपासणी करा');
  String get settingsStorageRefresh =>
      _pick('Retry health check', 'आरोग्य तपासणी पुन्हा करा');
  String get settingsStorageLoading =>
      _pick('Checking the local database…', 'स्थानिक डेटाबेस तपासत आहे…');
  String get settingsStorageError => _pick(
    'The local database health check could not run.',
    'स्थानिक डेटाबेस आरोग्य तपासणी चालवता आली नाही.',
  );
  String storageCheckedAt(String value) =>
      _pick('Checked $value', '$value रोजी तपासले');
  String get settingsStorageForeignKeysDisabled => _pick(
    'Foreign key enforcement is disabled.',
    'फॉरेन की अंमलबजावणी बंद आहे.',
  );
  String get settingsPhaseNote => _pick(
    'Company setup and broader workspace controls arrive in Phase 4.',
    'कंपनी सेटअप आणि अधिक कार्यक्षेत्र नियंत्रणे टप्पा 4 मध्ये येतील.',
  );
  String get settingsResetTitle =>
      _pick('Reset preferences', 'प्राधान्ये रीसेट करा');
  String get settingsResetBody => _pick(
    'Restore the system theme and English language. Business records and '
        'the local database are not deleted.',
    'सिस्टम थीम आणि इंग्रजी भाषा पुनर्संचयित करा. व्यवसाय नोंदी आणि स्थानिक '
        'डेटाबेस हटवले जात नाहीत.',
  );
  String get settingsResetAction =>
      _pick('Reset preferences', 'प्राधान्ये रीसेट करा');
  String get settingsResetDone =>
      _pick('Preferences restored to defaults.', 'प्राधान्ये डीफॉल्टवर आली.');
  String get settingsSaveError => _pick(
    'Preferences could not be saved on this device.',
    'या उपकरणावर प्राधान्ये साठवता आली नाहीत.',
  );
  String get settingsResetDialogTitle =>
      _pick('Reset preferences?', 'प्राधान्ये रीसेट करायची?');
  String get settingsResetDialogBody => _pick(
    'Theme and language return to their defaults. This does not affect '
        'any business records.',
    'थीम आणि भाषा डीफॉल्टवर परत जातील. कोणत्याही व्यवसाय नोंदींवर परिणाम '
        'होणार नाही.',
  );
  String get settingsResetConfirm =>
      _pick('Reset preferences', 'प्राधान्ये रीसेट करा');
  String get settingsAccountTitle => _pick('Signed-in account', 'साइन-इन खाते');
  String get settingsAccountBody => _pick(
    'Your role controls which modules and financial actions are available. '
        'Sign out from this device to end the session.',
    'तुमची भूमिका कोणते मॉड्यूल आणि आर्थिक कृती उपलब्ध आहेत हे नियंत्रित करते. '
        'सेशन संपवण्यासाठी या उपकरणावरून साइन आउट करा.',
  );
  String get settingsSignOut => _pick('Sign out', 'साइन आउट');

  // Errors ------------------------------------------------------------------

  String get notFoundTitle => _pick('Page not found', 'पृष्ठ सापडले नाही');
  String get notFoundBody => _pick(
    'The address does not match any page in this workspace.',
    'हा पत्ता या कार्यक्षेत्रातील कोणत्याही पृष्ठाशी जुळत नाही.',
  );
  String get notFoundGoDashboard => _pick('Go to dashboard', 'डॅशबोर्डवर जा');
  String get startupTitle =>
      _pick('The workspace could not start', 'कार्यक्षेत्र सुरू होऊ शकले नाही');
  String get startupBody => _pick(
    'A required part of the local shell or preference storage failed to '
        'initialize. Try again. If the problem continues, copy the details '
        'and share them with support.',
    'स्थानिक शेल किंवा प्राधान्य साठवणीचा आवश्यक भाग सुरू होऊ शकला नाही. '
        'पुन्हा प्रयत्न करा. समस्या कायम राहिल्यास तपशील कॉपी करून सहाय्य '
        'केंद्राला द्या.',
  );
  String get startupDetails => _pick('Technical details', 'तांत्रिक तपशील');

  // Module catalogue strings ------------------------------------------------

  String moduleName(String id) =>
      isMarathi ? (_moduleNamesMr[id] ?? id) : (_moduleNamesEn[id] ?? id);

  String moduleDescription(String id) => isMarathi
      ? (_moduleDescriptionsMr[id] ?? '')
      : (_moduleDescriptionsEn[id] ?? '');

  static const Map<String, String> _moduleNamesEn = <String, String>{
    'dashboard': 'Dashboard',
    'company': 'Company',
    'customers': 'Customers',
    'suppliers': 'Suppliers',
    'products': 'Products',
    'purchases': 'Purchases',
    'sales': 'Sales',
    'purchase_returns': 'Purchase returns',
    'sales_returns': 'Sales returns',
    'inventory': 'Inventory',
    'warehouses': 'Warehouses',
    'stock_adjustments': 'Stock adjustments',
    'cash': 'Cash',
    'bank': 'Bank',
    'payments': 'Payments',
    'expenses': 'Expenses',
    'gst': 'GST',
    'accounting': 'Accounting',
    'general_ledger': 'General ledger',
    'trial_balance': 'Trial balance',
    'trading_account': 'Trading account',
    'profit_loss': 'Profit & loss',
    'balance_sheet': 'Balance sheet',
    'outstanding': 'Outstanding',
    'financial_years': 'Financial years',
    'users_roles': 'Users & roles',
    'approvals': 'Approvals',
    'audit_logs': 'Audit logs',
    'backup': 'Backup',
    'reports': 'Reports',
  };

  static const Map<String, String> _moduleNamesMr = <String, String>{
    'dashboard': 'डॅशबोर्ड',
    'company': 'कंपनी',
    'customers': 'ग्राहक',
    'suppliers': 'पुरवठादार',
    'products': 'उत्पादने',
    'purchases': 'खरेदी',
    'sales': 'विक्री',
    'purchase_returns': 'खरेदी परतावा',
    'sales_returns': 'विक्री परतावा',
    'inventory': 'साठा',
    'warehouses': 'गोदामे',
    'stock_adjustments': 'साठा समायोजन',
    'cash': 'रोख',
    'bank': 'बँक',
    'payments': 'पेमेंट्स',
    'expenses': 'खर्च',
    'gst': 'जीएसटी',
    'accounting': 'हिशोब',
    'general_ledger': 'सर्वसाधारण खातेवही',
    'trial_balance': 'ट्रायल बॅलन्स',
    'trading_account': 'व्यापार खाते',
    'profit_loss': 'नफा व तोटा',
    'balance_sheet': 'ताळेबंद',
    'outstanding': 'बाकी',
    'financial_years': 'आर्थिक वर्षे',
    'users_roles': 'वापरकर्ते व भूमिका',
    'approvals': 'मंजुरी',
    'audit_logs': 'ऑडिट लॉग',
    'backup': 'बॅकअप',
    'reports': 'अहवाल',
  };

  static const Map<String, String> _moduleDescriptionsEn = <String, String>{
    'dashboard':
        'Live operating picture for sales, stock, receivables and cash.',
    'company':
        'Legal identity, GST registrations, addresses and invoice branding.',
    'customers':
        'Customer ledger with GSTIN, credit terms and contact history.',
    'suppliers': 'Supplier ledger, purchase terms and payables context.',
    'products':
        'Dry coconut grades, packing variants and independent KG, piece and bag units.',
    'purchases':
        'Purchase invoices with taxable value, GST split, freight and payment status.',
    'sales':
        'Sales invoices with batch-level stock impact and outstanding tracking.',
    'purchase_returns':
        'Debit notes that reverse purchases and restore stock accurately.',
    'sales_returns': 'Credit notes with GST reversal and stock re-entry.',
    'inventory':
        'Weighted-average valuation across KG, pieces and bags without forced conversion.',
    'warehouses': 'Godown-wise stock locations, transfers and availability.',
    'stock_adjustments':
        'Audited corrections for shrinkage, damage and physical count variance.',
    'cash': 'Cash book with receipts, payments and daily closing balance.',
    'bank': 'Bank accounts, reconciliations and transaction matching.',
    'payments':
        'Customer receipts and supplier payments allocated against invoices.',
    'expenses': 'Operating expenses with GST input credit and cost centres.',
    'gst': 'Monthly GSTR summaries, tax liability and input credit register.',
    'accounting':
        'Double-entry journals generated from every business transaction.',
    'general_ledger':
        'Account-wise ledger drill-down with opening and closing balances.',
    'trial_balance':
        'Debit and credit agreement check before financial statements.',
    'trading_account':
        'Gross purchase, sales and direct cost summary for the period.',
    'profit_loss': 'Revenue, expenses and net profit with period comparison.',
    'balance_sheet': 'Assets, liabilities and equity that always balance.',
    'outstanding':
        'Ageing receivables and payables with party-level follow-up.',
    'financial_years':
        'April–March year control, opening balances and period locks.',
    'users_roles':
        'Owner, accountant and staff access with granular permissions.',
    'approvals': 'Maker-checker approval trails for financial changes.',
    'audit_logs': 'Immutable record of who changed what and when.',
    'backup': 'Local encrypted backup, restore verification and export.',
    'reports':
        'Operational and financial report centre with print-ready output.',
  };

  static const Map<String, String> _moduleDescriptionsMr = <String, String>{
    'dashboard': 'विक्री, साठा, वसुली बाकी आणि रोख यांचे प्रत्यक्ष चित्र.',
    'company': 'कायदेशीर ओळख, जीएसटी नोंदणी, पत्ते आणि बीजक ब्रँडिंग.',
    'customers': 'जीएसटीआयएन, उधारी अटी आणि संपर्क इतिहासासह ग्राहक खातेवही.',
    'suppliers': 'पुरवठादार खातेवही, खरेदी अटी आणि देय बाकीचा संदर्भ.',
    'products':
        'ड्राय कॉकणट ग्रेड, पॅकिंग प्रकार आणि स्वतंत्र किलो, नग व पोती एकके.',
    'purchases':
        'करपात्र मूल्य, जीएसटी विभाजन, वाहतूक आणि पेमेंट स्थितीसह खरेदी बीजके.',
    'sales': 'बॅचनिहाय साठा परिणाम आणि बाकी नोंदीसह विक्री बीजके.',
    'purchase_returns': 'खरेदी उलटवून साठा अचूकपणे परत आणणारी डेबिट नोट्स.',
    'sales_returns': 'जीएसटी उलट आणि साठा पुनर्नोंदीसह क्रेडिट नोट्स.',
    'inventory':
        'किलो, नग आणि पोतींसाठी सक्तीच्या रूपांतरणाशिवाय भारित सरासरी मूल्यांकन.',
    'warehouses': 'गोदामनिहाय साठा स्थाने, बदली आणि उपलब्धता.',
    'stock_adjustments':
        'घट, नुकसान आणि प्रत्यक्ष मोजणीतील फरकासाठी ऑडिट केलेले साठा दुरुस्ती.',
    'cash': 'जमा, खर्च आणि दैनिक शिल्लकीसह रोख वही.',
    'bank': 'बँक खाती, मेळापत्रक आणि व्यवहार जुळवणी.',
    'payments': 'बीजकांविरुद्ध वाटप केलेली ग्राहक जमा आणि पुरवठादार देयके.',
    'expenses': 'जीएसटी इनपुट क्रेडिट आणि खर्च केंद्रांसह परिचालन खर्च.',
    'gst': 'मासिक जीएसटीआर सारांश, कर दायित्व आणि इनपुट क्रेडिट नोंदवही.',
    'accounting':
        'प्रत्येक व्यवसाय व्यवहारातून तयार होणारी दुहेरी नोंद जर्नल्स.',
    'general_ledger': 'सुरुवातीची व अंतिम शिल्लकीसह खात्यानिहाय खातेवही तपशील.',
    'trial_balance': 'आर्थिक विवरणपत्रांपूर्वी उधार व जमा जुळणी तपासणी.',
    'trading_account':
        'कालावधीतील एकूण खरेदी, विक्री आणि प्रत्यक्ष खर्च सारांश.',
    'profit_loss': 'कालावधी तुलनेसह उत्पन्न, खर्च आणि निव्वळ नफा.',
    'balance_sheet': 'नेहमी जुळणारी मालमत्ता, देणी आणि भांडवल.',
    'outstanding': 'पक्षनिहाय पाठपुराव्यासह वयानुसार वसुली व देय बाकी.',
    'financial_years':
        'एप्रिल–मार्च वर्ष नियंत्रण, प्रारंभिक शिल्लक आणि कालावधी लॉक.',
    'users_roles': 'मालक, अकाउंटंट आणि स्टाफसाठी सूक्ष्म परवानग्यांसह प्रवेश.',
    'approvals': 'आर्थिक बदलांसाठी निर्माता-तपासक मंजुरी नोंदी.',
    'audit_logs': 'कोणी काय आणि कधी बदलले याची अपरिवर्तनीय नोंद.',
    'backup': 'स्थानिक एन्क्रिप्टेड बॅकअप, रिस्टोअर पडताळणी आणि निर्यात.',
    'reports': 'प्रिंट-रेडी आउटपुटसह परिचालन व आर्थिक अहवाल केंद्र.',
  };
}

final class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
    (supported) => supported.languageCode == locale.languageCode,
  );

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
