import 'package:amour/l10n/app_localizations.dart';
import 'package:amour/screens/app_status_screen.dart';
import 'package:amour/services/app_status_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('version comparison', () {
    expect(AppStatusService.compareVersions('1.0.0', '1.0.1'), lessThan(0));
    expect(AppStatusService.compareVersions('1.10.0', '1.9.2'), greaterThan(0));
    expect(AppStatusService.compareVersions('2.0', '2.0.0+7'), 0);
  });

  test('status JSON', () {
    final s = AppStatus.fromJson({'maintenance': true, 'maintenance_message': 'Back soon', 'min_version': '1.2.0'});
    expect(s.maintenance, isTrue);
    expect(s.maintenanceMessage, 'Back soon');
    expect(s.minVersion, '1.2.0');
  });

  group('gate', () {
    Future<void> pumpGate(WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 956);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(() => appStatus.debugSet(AppStatus.ok));
      await tester.pumpWidget(MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => AppStatusGate(child: child!),
          home: const Scaffold(body: Text('App content'))));
      await tester.pump();
    }

    testWidgets('maintenance covers the app and lifts when it ends', (tester) async {
      appStatus.version = '1.0.0';
      await pumpGate(tester);
      appStatus.debugSet(const AppStatus(maintenance: true));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('We’ll be right back'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);

      appStatus.debugSet(AppStatus.ok);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AppBlockView), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a too-old version must update; an optional one does not block', (tester) async {
      appStatus.version = '1.0.0';
      await pumpGate(tester);
      appStatus.debugSet(const AppStatus(minVersion: '1.2.0', latestVersion: '1.3.0'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Time to update'), findsOneWidget);
      expect(find.text('You have 1.0.0 · Latest 1.3.0'), findsOneWidget);

      appStatus.debugSet(const AppStatus(minVersion: '1.0.0', latestVersion: '1.3.0'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AppBlockView), findsNothing);
      expect(appStatus.softUpdateAvailable, isTrue);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
