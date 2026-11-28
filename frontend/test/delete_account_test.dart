import 'package:amour/data/account_store.dart';
import 'package:amour/l10n/app_localizations.dart';
import 'package:amour/screens/settings/delete_account_screen.dart';
import 'package:amour/screens/welcome_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(440, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (c) => Scaffold(body: Center(child: TextButton(
            onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const DeleteAccountScreen())),
            child: const Text('open')))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('reason step → confirm step; back returns to reasons; wrong password shows an error', (tester) async {
    await open(tester);
    expect(find.text('Why are you leaving?'), findsOneWidget);
    await tester.tap(find.text('I need a break'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);

    // Button stays disabled until a password is typed.
    final button = find.widgetWithText(InkWell, 'Delete my account');
    await tester.tap(find.text('Delete my account'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Delete your account?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'short');
    await tester.pump();
    await tester.tap(find.text('Delete my account'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('That password isn’t right'), findsOneWidget);
    expect(button, findsWidgets);

    // System back goes to step 1, keeping the chosen reason.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Why are you leaving?'), findsOneWidget);
  });

  testWidgets('correct password deletes the account and lands on Welcome', (tester) async {
    account.signIn(email: 'guna@example.com');
    await open(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Correct123');
    await tester.pump();
    await tester.tap(find.text('Delete my account'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(account.email, isEmpty);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Your account has been deleted'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
