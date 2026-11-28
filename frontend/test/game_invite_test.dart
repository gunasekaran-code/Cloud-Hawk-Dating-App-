import 'package:amour/data/game_invites_store.dart';
import 'package:amour/data/mock.dart';
import 'package:amour/l10n/app_localizations.dart';
import 'package:amour/screens/chat_screen.dart';
import 'package:amour/screens/game/truth_dare_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> openChat(WidgetTester tester, Profile p) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChatScreen(profile: p)));
    await tester.pump();
  }

  testWidgets('Join opens their game in joining mode and clears the invite', (tester) async {
    final p = profiles.first;
    gameInvites.receive(p);
    await openChat(tester, p);
    expect(find.text('${p.name} wants to play Truth or Dare'), findsOneWidget);

    await tester.tap(find.text('Join'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(TruthDareScreen), findsOneWidget);
    expect(find.text('Joining ${p.name}’s game…'), findsOneWidget);
    expect(gameInvites.hasInviteFrom(p), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Not now dismisses the card', (tester) async {
    final p = profiles[1];
    gameInvites.receive(p);
    await openChat(tester, p);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('${p.name} wants to play Truth or Dare'), findsNothing);
    expect(find.text('We’ll let ${p.name} know you can’t play right now'), findsOneWidget);
  });

  testWidgets('the dice joins a pending invite instead of starting a new game', (tester) async {
    final p = profiles[2];
    gameInvites.receive(p);
    await openChat(tester, p);
    await tester.tap(find.byTooltip('Play Truth or Dare with ${p.name}'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Joining ${p.name}’s game…'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no invite, no card', (tester) async {
    await openChat(tester, profiles[3]);
    expect(find.text('Join'), findsNothing);
  });
}
