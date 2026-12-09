import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme', () {
    test('uses the green-tinted paper canvas and deep green primary', () {
      expect(AppTheme.light.scaffoldBackgroundColor, AppColors.ivory);
      expect(AppTheme.light.colorScheme.onSurface, AppColors.ink);
      expect(AppTheme.light.colorScheme.primary, AppColors.orangeDeep);
      expect(AppTheme.light.textTheme.bodyMedium?.fontFamily, 'Manrope');
    });

    test('provides a complete dark theme', () {
      expect(AppTheme.dark.brightness, Brightness.dark);
      expect(AppTheme.dark.scaffoldBackgroundColor, AppColors.darkCanvas);
      expect(
        AppTheme.dark.textTheme.headlineMedium?.fontWeight,
        FontWeight.w800,
      );
    });

    test('buttons meet the 46px desktop touch target', () {
      final style = AppTheme.light.filledButtonTheme.style;
      expect(
        style?.minimumSize?.resolve(const <WidgetState>{}),
        const Size(0, 46),
      );
    });
  });

  group('Breakpoints', () {
    test('classifies compact, medium and expanded windows', () {
      expect(AppBreakpoints.fromWidth(390), WindowClass.compact);
      expect(AppBreakpoints.fromWidth(839), WindowClass.compact);
      expect(AppBreakpoints.fromWidth(840), WindowClass.medium);
      expect(AppBreakpoints.fromWidth(1199), WindowClass.medium);
      expect(AppBreakpoints.fromWidth(1200), WindowClass.expanded);
    });
  });

  testWidgets('brand mark and wordmark render', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: Center(child: AppLogo())),
      ),
    );
    expect(find.byType(BrandMark), findsOneWidget);
    expect(find.text('Dry Coconut'), findsOneWidget);
    expect(find.text('TRADING ERP'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppCard triggers its tap callback', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: AppCard(
              onTap: () => tapped = true,
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    expect(tapped, isTrue);
  });

  testWidgets('AppBadge shows its label and icon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: AppBadge(
            label: 'Phase 1',
            tone: AppBadgeTone.orange,
            icon: Icons.bolt_rounded,
          ),
        ),
      ),
    );
    expect(find.text('Phase 1'), findsOneWidget);
    expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
  });
}
