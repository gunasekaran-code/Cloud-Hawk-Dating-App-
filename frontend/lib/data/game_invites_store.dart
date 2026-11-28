import 'package:flutter/foundation.dart';
import 'mock.dart';

/// Truth or Dare invites other members have sent you, keyed by their profile id
/// (frontend only — seeded from mock data; call [receive] from the socket's invite event).
class GameInvitesStore extends ChangeNotifier {
  /// An unanswered invite stops showing after this long.
  static const ttl = Duration(minutes: 30);

  // Ananya (id 1) invited you 12 minutes ago — matches the seeded notification.
  final Map<String, DateTime> _incoming = {'1': DateTime.now().subtract(const Duration(minutes: 12))};

  bool hasInviteFrom(Profile p) {
    final sent = _incoming[p.id];
    return sent != null && DateTime.now().difference(sent) < ttl;
  }

  /// [p] invited you to play.
  void receive(Profile p) {
    _incoming[p.id] = DateTime.now();
    notifyListeners();
  }

  /// You're joining [p]'s game.
  void accept(Profile p) => _answer(p); // BACKEND: accept the invite.

  /// "Not now": [p] is told you can't play right now.
  void decline(Profile p) => _answer(p); // BACKEND: decline the invite.

  void _answer(Profile p) {
    if (_incoming.remove(p.id) != null) notifyListeners();
  }
}

final gameInvites = GameInvitesStore();
