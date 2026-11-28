import 'package:amour/data/location_store.dart';
import 'package:amour/l10n/app_localizations.dart';
import 'package:amour/screens/location_permission_screen.dart';
import 'package:amour/services/location_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales, home: home));
    await tester.pump();
  }

  testWidgets('explains why before asking', (tester) async {
    locationStore.access = LocationAccess.denied;
    await pump(tester, const LocationPermissionScreen());
    expect(find.text('Find people near you'), findsOneWidget);
    expect(find.textContaining('approximate area'), findsOneWidget);
    expect(find.text('Allow location'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
  });

  testWidgets('blocked: sends the member to Settings', (tester) async {
    locationStore.access = LocationAccess.blocked;
    await pump(tester, const LocationPermissionScreen());
    expect(find.text('Location access is off'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);
    expect(find.text('Allow location'), findsNothing);
  });

  testWidgets('device location off: explains and offers Settings', (tester) async {
    locationStore.access = LocationAccess.serviceOff;
    await pump(tester, const LocationPermissionScreen());
    expect(find.text('Location is turned off'), findsOneWidget);
    expect(find.text('Switch Location Services on'), findsOneWidget);
  });

  testWidgets('Discover banner shows only while location is off', (tester) async {
    locationStore.access = LocationAccess.denied;
    await pump(tester, const Scaffold(body: LocationBanner()));
    expect(find.text('Turn on location to see people near you'), findsOneWidget);

    locationStore.access = LocationAccess.granted;
    locationStore.notifyListeners();
    await tester.pump();
    expect(find.text('Turn on location to see people near you'), findsNothing);
  });
}
