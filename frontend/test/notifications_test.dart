import 'package:amour/data/notifications_store.dart';
import 'package:amour/l10n/app_localizations.dart';
import 'package:amour/screens/notifications_screen.dart';
import 'package:amour/widgets/gold_border.dart';
import 'package:amour/widgets/profile_bits.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('special notifications sit on top in GoldPriceCards; mark all read clears unread', (tester) async {
    tester.view.physicalSize = const Size(440, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NotificationsScreen()));
    await tester.pump();

    final special = notificationsStore.special, normal = notificationsStore.normal;
    expect(special, isNotEmpty);
    expect(find.byType(GoldPriceCard), findsNWidgets(special.length));
    expect(find.byType(AppCard), findsNWidgets(normal.length));
    // Special section comes first.
    expect(tester.getTopLeft(find.text('Special')).dy, lessThan(tester.getTopLeft(find.text('Activity')).dy));

    expect(notificationsStore.hasUnreadSpecial, isTrue);
    await tester.tap(find.text('Mark all as read'));
    await tester.pump();
    expect(notificationsStore.hasUnread, isFalse);
    expect(find.text('Mark all as read'), findsNothing);
  });
}
