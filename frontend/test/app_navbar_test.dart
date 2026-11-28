import 'package:amour/widgets/app_navbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const items = [
    AppNavItem(icon: Icons.auto_awesome_outlined, activeIcon: Icons.auto_awesome, label: 'Discover'),
    AppNavItem(icon: Icons.favorite_border, activeIcon: Icons.favorite, label: 'Matches'),
    AppNavItem(icon: Icons.chat_bubble_outline, activeIcon: Icons.chat_bubble, label: 'Chats'),
    AppNavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Profile'),
  ];

  Future<List<int>> pumpBar(WidgetTester tester) async {
    final selected = <int>[];
    var current = 0;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(builder: (context, setState) => Scaffold(
      bottomNavigationBar: AppNavBar(items: items, currentIndex: current,
          onSelected: (k) { selected.add(k); setState(() => current = k); }),
    ))));
    return selected;
  }

  testWidgets('dragging the lens along the bar opens the tab it is released on', (tester) async {
    final selected = await pumpBar(tester);
    final from = tester.getCenter(find.byIcon(Icons.auto_awesome));   // selected tab
    final to = tester.getCenter(find.byIcon(Icons.chat_bubble_outline));

    final gesture = await tester.startGesture(from);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(selected, isEmpty, reason: 'nothing opens until the finger lifts');
    await tester.pump(const Duration(milliseconds: 300)); // finger rests: no flick
    await gesture.up();
    await tester.pumpAndSettle();

    expect(selected, [2]);
    expect(find.byIcon(Icons.chat_bubble), findsOneWidget);
  });

  testWidgets('tapping a tab still opens it', (tester) async {
    final selected = await pumpBar(tester);
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(selected, [3]);
  });
}
