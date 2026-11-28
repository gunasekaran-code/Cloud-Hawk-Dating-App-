import 'package:flutter/foundation.dart';
import 'mock.dart';

/// Someone who liked the signed-in user; [superCrush] ones are pinned and highlighted.
class IncomingLike {
  final Profile profile;
  final bool superCrush;
  const IncomingLike(this.profile, {this.superCrush = false});
}


/// People who liked the user and are waiting for a like back (frontend only — seeded from mock data).
class LikesStore extends ChangeNotifier {
  /// Profile id → whether they sent a SuperCrush, in the order they arrived.
  static const _seed = {'1': true, '9': true, '3': false, '7': false, '10': false, '5': false, '2': false};

  final List<IncomingLike> _likes = [
    for (final e in _seed.entries)
      for (final p in profiles)
        if (p.id == e.key) IncomingLike(p, superCrush: e.value),
  ];

  List<IncomingLike> get superCrushes => _likes.where((l) => l.superCrush).toList();
  List<IncomingLike> get likes => _likes.where((l) => !l.superCrush).toList();
  int get count => _likes.length;

  /// Removes [p] once the user has liked them back or passed.
  void resolve(Profile p) {
    _likes.removeWhere((l) => l.profile.id == p.id);
    notifyListeners();
  }
}

final likesStore = LikesStore();
