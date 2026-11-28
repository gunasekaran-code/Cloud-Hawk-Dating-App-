import 'package:amour/l10n/app_localizations.dart';
import 'package:amour/screens/connection_error_screen.dart';
import 'package:amour/services/connection_monitor.dart';
import 'package:amour/widgets/connection_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpGate(WidgetTester tester) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (_, child) => ConnectionGate(child: child!),
        home: const Scaffold(body: Center(child: Text('App content')))));
    await tester.pump();
  }

  testWidgets('server down covers the app; recovering removes it and says so', (tester) async {
    await pumpGate(tester);
    expect(find.byType(ConnectionErrorView), findsNothing);

    connectionMonitor.reportServerDown();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('We can’t reach Amour'), findsOneWidget);
    expect(find.byType(ConnectionArt), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    connectionMonitor.reportServerOk();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ConnectionErrorView), findsNothing);
    expect(find.text('You’re back online'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('offline page shows the tips; a failed retry explains why', (tester) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ConnectionErrorView(problem: ConnectionProblem.offline, onRetry: () async => false)));
    await tester.pump();
    expect(find.text('You’re offline'), findsOneWidget);
    expect(find.text('Make sure Airplane mode is off'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Still offline — check your connection'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
