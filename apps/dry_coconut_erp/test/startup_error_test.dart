import 'package:dry_coconut_erp/src/app/startup_error_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  testWidgets('startup failures explain the problem and offer a retry', (
    tester,
  ) async {
    var retries = 0;

    await tester.pumpWidget(
      StartupErrorApp(
        error: StateError('preference storage unavailable'),
        onRetry: () async {
          retries++;
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('The workspace could not start'), findsOneWidget);
    expect(find.text('Technical details'), findsOneWidget);
    final details = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(details.data, contains('preference storage unavailable'));
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(retries, 1);
    expect(tester.takeException(), isNull);
  });
}
