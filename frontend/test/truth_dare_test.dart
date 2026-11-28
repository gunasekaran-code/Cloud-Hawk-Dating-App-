import 'package:amour/data/mock.dart';
import 'package:amour/screens/game/truth_dare_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final partner = profiles.firstWhere((p) => p.online);

  Future<void> open(WidgetTester tester, {bool invitedByPartner = false}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: TruthDareScreen(partner: partner, invitedByPartner: invitedByPartner)));
  }

  testWidgets('inviting: waits for the chat partner, then you play first — no room code', (tester) async {
    await open(tester);
    expect(find.text('Waiting for ${partner.name}…'), findsOneWidget);
    expect(find.textContaining('code', findRichText: true), findsNothing);

    await tester.pump(const Duration(seconds: 4));          // partner accepts
    await tester.pump();
    expect(find.text('${partner.name} joined!'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1100));  // short "joined" moment
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('CONNECTED'), findsOneWidget);
    expect(find.textContaining('You go first'), findsOneWidget);

    await tester.tap(find.text('TRUTH'));
    await tester.pump();
    expect(find.textContaining('is choosing', findRichText: true), findsOneWidget);

    // Leave so pending simulated turns are cancelled.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('invited by the partner: joins their game and they go first', (tester) async {
    await open(tester, invitedByPartner: true);
    expect(find.text('Joining ${partner.name}’s game…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.textContaining('${partner.name} goes first'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no answer: offers to invite again', (tester) async {
    final c = TruthDareController(myName: 'Guna', partnerName: partner.name, simulate: false)..start();
    addTearDown(c.dispose);
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: TruthDareScreen(partner: partner, controller: c)));

    await tester.pump(TruthDareController.inviteTimeout);
    await tester.pumpAndSettle();
    expect(find.text('${partner.name} hasn’t joined yet'), findsOneWidget);
    expect(find.text('Invite ${partner.name} again'), findsOneWidget);
  });
}
