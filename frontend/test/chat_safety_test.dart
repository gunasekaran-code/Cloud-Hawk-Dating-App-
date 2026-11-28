import 'package:amour/data/account_store.dart';
import 'package:amour/data/mock.dart';
import 'package:amour/l10n/app_localizations.dart';
import 'package:amour/screens/chat_screen.dart';
import 'package:amour/screens/matches_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(account.reset);

  Future<void> openChatFromList(WidgetTester tester, Profile p) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: MatchesScreen(chatsOnly: true))));
    await tester.pumpAndSettle();
    await tester.tap(find.text(p.name));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
  }

  testWidgets('unmatch from the chat menu closes the chat and drops them from Chats', (tester) async {
    final p = profiles.first;
    await openChatFromList(tester, p);
    expect(find.text('View profile'), findsOneWidget);
    expect(find.text('Report ${p.name}'), findsOneWidget);

    await tester.tap(find.text('Unmatch ${p.name}'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unmatch'));          // confirm
    await tester.pumpAndSettle();

    expect(account.isUnmatched(p), isTrue);
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.text('You unmatched ${p.name}'), findsOneWidget);
    expect(find.descendant(of: find.byType(ListTile), matching: find.text(p.name)), findsNothing);
  });

  testWidgets('block from the chat menu', (tester) async {
    final p = profiles[1];
    await openChatFromList(tester, p);
    await tester.tap(find.text('Block ${p.name}'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(account.isBlocked(p), isTrue);
    expect(find.byType(ChatScreen), findsNothing);
  });

  testWidgets('cancelling keeps the chat open', (tester) async {
    final p = profiles.first;
    await openChatFromList(tester, p);
    await tester.tap(find.text('Unmatch ${p.name}'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(account.isUnmatched(p), isFalse);
    expect(find.byType(ChatScreen), findsOneWidget);
  });
}
