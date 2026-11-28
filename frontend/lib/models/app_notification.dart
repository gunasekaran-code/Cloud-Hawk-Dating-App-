import '../data/mock.dart' show Profile;

/// What a notification is about. The first four are *special*: shown pinned at the top
/// of the notifications screen in gold-rimmed cards, and flagged on the bell with the
/// SuperCrush star. The rest are normal activity.
enum NotificationKind {
  superCrush, match, gameInvite, boost,
  like, message, profileView, verified, tip;

  bool get special => index <= NotificationKind.boost.index;
}

/// One notification. [title] and [body] arrive ready to show (from the server).
class AppNotification {
  final String id;
  final NotificationKind kind;
  final String title, body;
  final DateTime time;
  /// The member it's about, if any (not for Boost, tips, …).
  final Profile? profile;
  bool read;

  AppNotification({required this.id, required this.kind, required this.title, required this.body,
      required this.time, this.profile, this.read = false});

  bool get special => kind.special;
}
