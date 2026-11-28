import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import 'mock.dart';

/// The signed-in member's notifications, newest first (frontend only — seeded from mock data;
/// replace [_seed] with the server's list and push new ones through [add]).
class NotificationsStore extends ChangeNotifier {
  final List<AppNotification> _all = _seed();

  List<AppNotification> get special => _all.where((n) => n.special).toList();
  List<AppNotification> get normal => _all.where((n) => !n.special).toList();
  bool get isEmpty => _all.isEmpty;
  bool get hasUnread => _all.any((n) => !n.read);
  bool get hasUnreadSpecial => _all.any((n) => n.special && !n.read);

  void add(AppNotification n) {
    _all.insert(0, n);
    notifyListeners();
  }

  void markRead(AppNotification n) {
    if (n.read) return;
    n.read = true; // BACKEND: mark read on the server.
    notifyListeners();
  }

  void markAllRead() {
    for (final n in _all) {
      n.read = true;
    }
    notifyListeners(); // BACKEND: mark all read on the server.
  }

  static List<AppNotification> _seed() {
    final now = DateTime.now();
    Profile who(String id) => profiles.firstWhere((p) => p.id == id);
    var seq = 0;
    AppNotification n(NotificationKind kind, Duration ago, String title, String body,
            {Profile? profile, bool read = false}) =>
        AppNotification(id: 'n${seq++}', kind: kind, title: title, body: body, time: now.subtract(ago),
            profile: profile, read: read);

    final ishita = who('7'), vikram = who('6'), ananya = who('1'), kavya = who('5'),
        arjun = who('4'), meera = who('3');
    return [
      n(NotificationKind.superCrush, const Duration(minutes: 4), '${ishita.name} SuperCrushed you',
          'You’re at the top of their list — like back to match instantly.', profile: ishita),
      n(NotificationKind.gameInvite, const Duration(minutes: 12), '${ananya.name} wants to play Truth or Dare',
          'Tap to join the game.', profile: ananya),
      n(NotificationKind.like, const Duration(minutes: 25), '${kavya.name} liked you',
          'Like them back to start chatting.', profile: kavya),
      n(NotificationKind.message, const Duration(minutes: 48), '${arjun.name} sent you a message',
          '“Coffee this weekend?”', profile: arjun),
      n(NotificationKind.match, const Duration(hours: 3), 'You matched with ${vikram.name}',
          'Say hi before the spark fades.', profile: vikram, read: true),
      n(NotificationKind.profileView, const Duration(hours: 5), '${meera.name} viewed your profile',
          'Maybe it’s time to say hello?', profile: meera),
      n(NotificationKind.boost, const Duration(hours: 20), 'Your Boost is live',
          'More people will see you for the next 24 hours.', read: true),
      n(NotificationKind.verified, const Duration(days: 1, hours: 2), 'You’re verified',
          'The blue badge now shows on your profile.', read: true),
      n(NotificationKind.tip, const Duration(days: 3), 'Add a short bio',
          'Profiles with a bio get more matches.', read: true),
    ];
  }
}

final notificationsStore = NotificationsStore();
