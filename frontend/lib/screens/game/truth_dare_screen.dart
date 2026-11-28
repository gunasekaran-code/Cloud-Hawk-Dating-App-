import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../data/mock.dart' show Profile;
import '../../data/profile_store.dart';
import '../../services/haptics.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/profile_bits.dart' show AppImage;
import '../../widgets/states.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Model
// ─────────────────────────────────────────────────────────────────────────────

/// connecting: invite sent (or being accepted), waiting for both players to be in.
/// noAnswer:   the partner didn't join in time.
/// playing:    both in the game.
enum TdPhase { connecting, noAnswer, playing }

enum TdKind {
  truth('Truth', Icons.favorite_rounded),
  dare('Dare', Icons.local_fire_department_rounded);

  final String label;
  final IconData icon;
  const TdKind(this.label, this.icon);

  /// Fill for the Truth / Dare buttons and the prompt's kind tag.
  List<Color> get gradient => this == truth
      ? const [AppColors.primary, AppColors.accent]
      : const [AppColors.primary, AppColors.accent];
  Color get tint => this == truth ? AppColors.primary : AppColors.ruby;
}

enum TdCategory {
  longDistance('💬', 'Long Distance'),
  couples('❤️', 'Couples'),
  crush('😏', 'Crush'),
  girlfriend('😍', 'Girlfriend'),
  boyfriend('💪', 'Boyfriend');

  final String emoji, label;
  const TdCategory(this.emoji, this.label);
}

enum TdIntensity {
  soft('😊', 'Soft', 'Light and fun — perfect for breaking the ice'),
  flirty('😉', 'Flirty', 'A little cheeky — turn up the charm'),
  bold('🔥', 'Bold', 'Step outside your comfort zone'),
  extreme('😈', 'Extreme', 'No holding back — for the fearless only');

  final String emoji, label, blurb;
  const TdIntensity(this.emoji, this.label, this.blurb);
}

/// One card on the table: who it's for, what kind, and the question / task itself.
@immutable
class TdPrompt {
  final TdKind kind;
  final TdIntensity intensity;
  final String text;
  /// True when the local player has to answer it.
  final bool forMe;
  const TdPrompt({required this.kind, required this.intensity, required this.text, required this.forMe});
}

// ─────────────────────────────────────────────────────────────────────────────
// Controller — UI state only. Every place the backend plugs in is marked
// `BACKEND:`. With [simulate] on (the default) the chat partner accepts the
// invite, picks and takes turns so the whole flow can be tried without a server.
//
// No rooms or codes: the game is always between the two people in a chat.
// - You tap the dice in the chat → [invitedByPartner] = false: an invite goes to
//   the partner and you wait until they join. You go first.
// - The partner invited you (e.g. from their chat / a push) → [invitedByPartner]
//   = true: you join their game straight away and they go first.
// ─────────────────────────────────────────────────────────────────────────────

class TruthDareController extends ChangeNotifier {
  /// How long to wait for the partner before offering to invite again.
  static const inviteTimeout = Duration(seconds: 45);
  /// The short "they joined!" moment before the game opens.
  static const _arrivalPause = Duration(milliseconds: 1100);

  final String myName, partnerName;
  final bool invitedByPartner, simulate;
  /// Whether the partner was online when the invite went out (simulation answers faster).
  final bool partnerActive;

  TruthDareController({required this.myName, required this.partnerName, this.invitedByPartner = false,
      this.partnerActive = true, this.simulate = true});

  TdPhase phase = TdPhase.connecting;
  /// Both players are in; shown briefly on the waiting screen before the game opens.
  bool partnerArrived = false;
  bool partnerOnline = false, myTurn = false;
  int round = 1;
  TdPrompt? prompt;
  TdCategory category = TdCategory.longDistance;
  TdIntensity intensity = TdIntensity.soft;

  int _picksThisRound = 0;
  final _timers = <Timer>[];
  final _rng = Random();

  bool get canPick => phase == TdPhase.playing && partnerOnline && myTurn;

  /// Sends the invite to the chat partner — or accepts theirs — and waits for both to be in.
  void start() {
    _cancelTimers();
    phase = TdPhase.connecting;
    partnerArrived = false;
    notifyListeners();
    if (invitedByPartner) {
      // BACKEND: accept the partner's invite; call [partnerJoined] when the server confirms.
      if (simulate) _later(const Duration(milliseconds: 1400), partnerJoined);
    } else {
      // BACKEND: send the invite to the partner (push notification + a card in the chat);
      // call [partnerJoined] on the socket's "partner joined" event.
      _later(inviteTimeout, _noAnswer);
      if (simulate) _later(Duration(seconds: partnerActive ? 4 : 9), partnerJoined);
    }
  }

  /// The partner accepted the invite (or came back after leaving).
  void partnerJoined() {
    if (phase == TdPhase.connecting) {
      if (partnerArrived) return;
      _cancelTimers();
      partnerArrived = true;
      Haptics.success();
      notifyListeners();
      _later(_arrivalPause, () {
        _enterGame(iStart: !invitedByPartner);
        if (simulate && !myTurn) _partnerTurnSoon();
      });
    } else if (phase == TdPhase.playing && !partnerOnline) {
      partnerOnline = true;
      Haptics.success();
      notifyListeners();
    }
  }

  /// BACKEND: call from the socket's "partner left" event. The game pauses and the
  /// local player goes first when the partner returns.
  void partnerLeft() {
    _cancelTimers();
    partnerOnline = false;
    myTurn = true;
    Haptics.warning();
    notifyListeners();
  }

  /// BACKEND: call when the partner picks; [text] is the prompt the server dealt them.
  void partnerPicked(TdKind kind, String text, {TdIntensity? level}) {
    prompt = TdPrompt(kind: kind, intensity: level ?? intensity, text: text, forMe: false);
    myTurn = true;
    _countPick();
    Haptics.selection();
    notifyListeners();
  }

  void pick(TdKind kind) {
    if (!canPick) return;
    Haptics.medium();
    // BACKEND: send the pick; the server deals the prompt for [category] × [intensity].
    prompt = TdPrompt(kind: kind, intensity: intensity, text: _draw(kind, intensity), forMe: true);
    myTurn = false;
    _countPick();
    notifyListeners();
    if (simulate) _partnerTurnSoon();
  }

  void setCategory(TdCategory c) {
    if (c == category) return;
    Haptics.selection();
    category = c; // BACKEND: sync to the game.
    notifyListeners();
  }

  void setIntensity(TdIntensity i) {
    if (i == intensity) return;
    Haptics.selection();
    intensity = i; // BACKEND: sync to the game.
    notifyListeners();
  }

  /// The partner left mid-game: nudge them to come back.
  void askToRejoin() {
    // BACKEND: re-send the invite to the partner.
    if (simulate && phase == TdPhase.playing && !partnerOnline) {
      _later(const Duration(seconds: 3), partnerJoined);
    }
  }

  /// Ends the game (or withdraws the invite) for both players.
  void leave() {
    // BACKEND: tell the partner we left / cancel the pending invite.
    _cancelTimers();
  }

  /// Debug only: flip the partner's presence to preview the paused state.
  void debugTogglePartner() => partnerOnline ? partnerLeft() : partnerJoined();

  void _noAnswer() {
    if (phase != TdPhase.connecting || partnerArrived) return;
    _cancelTimers();
    // BACKEND: withdraw the expired invite.
    phase = TdPhase.noAnswer;
    Haptics.warning();
    notifyListeners();
  }

  void _enterGame({required bool iStart}) {
    partnerOnline = true;
    myTurn = iStart;
    round = 1;
    prompt = null;
    _picksThisRound = 0;
    phase = TdPhase.playing;
    notifyListeners();
  }

  void _countPick() {
    if (++_picksThisRound < 2) return;
    _picksThisRound = 0;
    round++;
  }

  void _partnerTurnSoon() => _later(const Duration(milliseconds: 2800), () {
        if (!partnerOnline || myTurn) return;
        final kind = TdKind.values[_rng.nextInt(2)];
        partnerPicked(kind, _draw(kind, intensity));
      });

  void _later(Duration d, VoidCallback f) => _timers.add(Timer(d, f));

  void _cancelTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  String _draw(TdKind kind, TdIntensity level) {
    final list = _promptBank[level]![kind]!;
    return list[_rng.nextInt(list.length)];
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }
}

/// BACKEND: placeholder prompts until the server deals them.
const _promptBank = <TdIntensity, Map<TdKind, List<String>>>{
  TdIntensity.soft: {
    TdKind.truth: [
      'What is your favourite part of the moment right before a call starts?',
      'What was your very first impression of me?',
      'Which song reminds you of us?',
    ],
    TdKind.dare: [
      'Send me the last photo in your camera roll',
      'Describe your day using only three emojis',
      'Sing the chorus of the last song you listened to',
    ],
  },
  TdIntensity.flirty: {
    TdKind.truth: [
      'What is the most attractive thing I do without realising it?',
      'When did you first want to hold my hand?',
      'What outfit of mine is your favourite?',
    ],
    TdKind.dare: [
      'Send me a voice note saying my name the way you like it most',
      'Give me your best pickup line — and mean it',
      'Wink at the camera and hold it for five seconds',
    ],
  },
  TdIntensity.bold: {
    TdKind.truth: [
      'What is something you have never told me but want to?',
      'What is the boldest thing you would do for me?',
      'When did you feel most jealous about us?',
    ],
    TdKind.dare: [
      'Record a 20-second video telling me what you miss about me',
      'Plan our next date out loud, right now, in detail',
      'Change your wallpaper to a photo of us for a day',
    ],
  },
  TdIntensity.extreme: {
    TdKind.truth: [
      'What is the one fear about us you have never said out loud?',
      'What is something you would change about how we started?',
      'What is the biggest secret you have kept from me?',
    ],
    TdKind.dare: [
      'Tell me one thing about yourself that only being with me has revealed',
      'Write me a three-line love letter and read it aloud',
      'Let me pick your status message for the next hour',
    ],
  },
};

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

/// Below this width the layout is a phone; at or above [_wide] the game splits into
/// two columns (prompt on the left, settings on the right).
const _tablet = 600.0, _wide = 960.0;
const _formMaxWidth = 520.0, _gameMaxWidth = 1120.0, _pickMaxWidth = 520.0;
const _connectMaxWidthTablet = 600.0, _connectMaxWidthWide = 680.0, _connectButtonsMaxWidth = 360.0;

/// Truth or Dare with the person you're chatting with, each on your own phone.
/// Opening it invites [partner] and waits for them; once they join you take turns
/// picking Truth or Dare.
class TruthDareScreen extends StatefulWidget {
  /// The chat partner you play with.
  final Profile partner;
  /// True when [partner] invited you: you join their game instead of waiting.
  final bool invitedByPartner;
  /// Plug in a backend-driven controller; defaults to a self-simulating one.
  final TruthDareController? controller;
  const TruthDareScreen({super.key, required this.partner, this.invitedByPartner = false, this.controller});

  @override
  State<TruthDareScreen> createState() => _TruthDareScreenState();
}

class _TruthDareScreenState extends State<TruthDareScreen> {
  late final TruthDareController _c = widget.controller ?? TruthDareController(
    myName: currentUser.name.trim().isEmpty ? 'You' : currentUser.name.trim(),
    partnerName: widget.partner.name,
    partnerActive: widget.partner.online,
    invitedByPartner: widget.invitedByPartner,
  );

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) _c.start();
  }

  @override
  void dispose() {
    _c.leave();
    if (widget.controller == null) _c.dispose();
    super.dispose();
  }

  Future<void> _confirmLeave() async {
    final ok = await showConfirmDialog(context, title: 'Leave the game?',
        message: 'The game ends for you and ${_c.partnerName}. You can start a new one from the chat any time.',
        confirm: 'Leave', destructive: true);
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _c, builder: (context, _) {
    final playing = _c.phase == TdPhase.playing;
    return PopScope(
      // Leaving while waiting just withdraws the invite; mid-game it asks first.
      canPop: !playing,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _confirmLeave(); },
      child: Scaffold(body: SafeArea(child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final gutter = w >= _tablet ? AppSpacing.xxl : AppSpacing.xl;
        final body = switch (_c.phase) {
          TdPhase.connecting || TdPhase.noAnswer => _Connecting(c: _c, partner: widget.partner, width: w,
              onCancel: () => Navigator.maybePop(context)),
          TdPhase.playing => _Game(c: _c, width: w, onRejoin: _c.askToRejoin, onLeave: _confirmLeave),
        };
        return Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, AppSpacing.sm, 0),
            child: SizedBox(height: 44, child: Stack(alignment: Alignment.center, children: [
              Text('Truth or Dare', style: AppText.h4),
              Align(alignment: Alignment.centerLeft, child: AppIconButton(Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Back', onPressed: () => Navigator.maybePop(context))),
            ]))),
          Expanded(child: LayoutBuilder(builder: (context, viewport) {
            final pad = EdgeInsets.fromLTRB(gutter, AppSpacing.md, gutter, AppSpacing.xxl);
            final maxWidth = playing ? _gameMaxWidth
                : w >= _wide ? _connectMaxWidthWide : w >= _tablet ? _connectMaxWidthTablet : _formMaxWidth;
            return SingleChildScrollView(
              padding: pad,
              // The waiting screen sits in the middle of the screen; it still scrolls when
              // the screen is short (landscape phone, split view).
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: playing ? 0 : max(0.0, viewport.maxHeight - pad.vertical)),
                child: Center(child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: AnimatedSwitcher(duration: AppDurations.base,
                      child: KeyedSubtree(key: ValueKey(_c.phase), child: body))))));
          })),
        ]);
      }))),
    );
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Connecting — waiting for the chat partner to join (or for their game to open)
// ─────────────────────────────────────────────────────────────────────────────

class _Connecting extends StatelessWidget {
  final TruthDareController c;
  final Profile partner;
  final double width;
  final VoidCallback onCancel;
  const _Connecting({required this.c, required this.partner, required this.width, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final name = c.partnerName;
    final noAnswer = c.phase == TdPhase.noAnswer, arrived = c.partnerArrived;
    final me = currentUser.photos.main;

    final String eyebrow, title, body;
    if (arrived) {
      eyebrow = 'Connected';
      title = c.invitedByPartner ? 'You’re in!' : '$name joined!';
      body = c.invitedByPartner ? '$name goes first. Get ready…' : 'You go first. Get ready…';
    } else if (noAnswer) {
      eyebrow = 'No answer';
      title = '$name hasn’t joined yet';
      body = 'They might be busy right now. Try again in a bit — or keep chatting and ask them.';
    } else if (c.invitedByPartner) {
      eyebrow = 'Joining';
      title = 'Joining $name’s game…';
      body = 'Connecting you both — this only takes a moment.';
    } else {
      eyebrow = 'Invite sent';
      title = 'Waiting for $name…';
      body = partner.online
          ? 'We’ve sent $name your invite. The game starts the moment they tap Join.'
          : '$name isn’t online right now. We’ve sent them a notification — the game starts as soon as they join.';
    }

    // Phone → tablet → web: bigger avatars, a longer link, and the content on a glass card.
    final roomy = width >= _tablet, wide = width >= _wide, compact = width < 360;
    final avatar = wide ? 128.0 : roomy ? 112.0 : compact ? 72.0 : 88.0;
    final link = wide ? 176.0 : roomy ? 136.0 : compact ? 60.0 : 92.0;

    final content = Column(mainAxisSize: MainAxisSize.min, children: [
      _Duo(
        me: _PlayerAvatar(name: c.myName, url: me?.url, bytes: me?.bytes, size: avatar),
        partner: _PlayerAvatar(name: name, url: partner.photos.isEmpty ? null : partner.photos.first,
            dimmed: !arrived, size: avatar),
        myName: 'You', partnerName: name, connected: arrived, stalled: noAnswer,
        avatarSize: avatar, linkWidth: link,
      ),
      SizedBox(height: roomy ? AppSpacing.section : AppSpacing.xxl),
      _Eyebrow(eyebrow),
      const SizedBox(height: AppSpacing.sm),
      AnimatedSwitcher(duration: AppDurations.base, child: Text(title, key: ValueKey(title),
          style: _titleStyle(width), textAlign: TextAlign.center)),
      const SizedBox(height: AppSpacing.sm),
      Text(body, style: AppText.bodyLarge.copyWith(color: AppColors.muted), textAlign: TextAlign.center),
      SizedBox(height: roomy ? AppSpacing.xxl : AppSpacing.xl),
      if (!arrived && !noAnswer) ...[
        Row(mainAxisSize: MainAxisSize.min, children: [
          const _PulseDot(color: AppColors.ruby),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(c.invitedByPartner ? 'Connecting…' : 'Waiting for $name to join…',
              style: AppText.bodyMedium.copyWith(color: AppColors.muted))),
        ]),
        const SizedBox(height: AppSpacing.lg),
        AppButton(c.invitedByPartner ? 'Cancel' : 'Cancel invite', variant: AppButtonVariant.ghost,
            onPressed: onCancel),
      ],
      if (noAnswer) ConstrainedBox(constraints: const BoxConstraints(maxWidth: _connectButtonsMaxWidth),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AppButton('Invite $name again', icon: Icons.casino_rounded, onPressed: c.start),
          const SizedBox(height: AppSpacing.sm),
          AppButton('Back to chat', variant: AppButtonVariant.ghost, onPressed: onCancel),
        ])),
    ]);

    if (!roomy) return content;
    return GlassCard(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: wide ? AppSpacing.section * 1.5 : AppSpacing.section,
          vertical: wide ? AppSpacing.section * 1.25 : AppSpacing.section),
      child: content,
    );
  }
}

/// You and your partner side by side, joined by a "connecting" link that becomes a heart.
class _Duo extends StatelessWidget {
  final Widget me, partner;
  final String myName, partnerName;
  final bool connected, stalled;
  final double avatarSize, linkWidth;
  const _Duo({required this.me, required this.partner, required this.myName, required this.partnerName,
      required this.connected, required this.stalled, required this.avatarSize, required this.linkWidth});

  @override
  Widget build(BuildContext context) {
    Widget person(Widget avatar, String label) => Column(mainAxisSize: MainAxisSize.min, children: [
      avatar,
      const SizedBox(height: AppSpacing.sm),
      SizedBox(width: avatarSize + 16, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center, style: AppText.labelLarge)),
    ]);
    return Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
      person(me, myName),
      // +6: the avatar's ring, so the link lines up with the photos' centres.
      SizedBox(height: avatarSize + 6, width: linkWidth, child: Center(child: AnimatedSwitcher(
        duration: AppDurations.base,
        transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
        child: connected
            ? Container(key: const ValueKey('heart'), width: avatarSize * .5, height: avatarSize * .5,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [AppColors.primary, AppColors.ruby]),
                    boxShadow: [BoxShadow(color: AppColors.ruby.withValues(alpha: .35), blurRadius: 18)]),
                child: Icon(Icons.favorite_rounded, color: AppColors.onPrimary, size: avatarSize * .25))
            : _LinkDots(key: const ValueKey('dots'), moving: !stalled),
      ))),
      person(partner, partnerName),
    ]);
  }
}

class _PlayerAvatar extends StatelessWidget {
  final String name;
  final String? url;
  final Uint8List? bytes;
  final bool dimmed;
  final double size;
  const _PlayerAvatar({required this.name, this.url, this.bytes, this.dimmed = false, this.size = 88});

  @override
  Widget build(BuildContext context) {
    final Widget image;
    if (bytes != null) {
      image = Image.memory(bytes!, width: size, height: size, fit: BoxFit.cover);
    } else if (url != null && url!.startsWith('http')) {
      image = AppImage(url!, width: size, height: size);
    } else {
      image = Container(width: size, height: size, color: AppColors.secondary, alignment: Alignment.center,
          child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              style: AppText.h2.copyWith(color: AppColors.primary)));
    }
    return AnimatedOpacity(duration: AppDurations.base, opacity: dimmed ? .5 : 1,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.glassStrong,
            border: Border.all(color: AppColors.glassBorder), boxShadow: AppShadows.card),
        child: ClipOval(child: image)));
  }
}

/// Three dots that light up in turn, left to right, like a signal travelling across.
class _LinkDots extends StatefulWidget {
  final bool moving;
  const _LinkDots({super.key, required this.moving});
  @override
  State<_LinkDots> createState() => _LinkDotsState();
}

class _LinkDotsState extends State<_LinkDots> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_LinkDots old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.moving && !MediaQuery.disableAnimationsOf(context)) {
      if (!_a.isAnimating) _a.repeat();
    } else {
      _a.stop();
      _a.value = 0;
    }
  }

  @override
  void dispose() { _a.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: _a, builder: (context, _) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.sm),
        Builder(builder: (context) {
          // Each dot peaks a third of a cycle after the previous one.
          final t = widget.moving ? (sin((_a.value - i / 3) * 2 * pi) + 1) / 2 : 0.0;
          return Container(width: 8 + 3 * t, height: 8 + 3 * t, decoration: BoxDecoration(shape: BoxShape.circle,
              color: Color.lerp(AppColors.border, AppColors.ruby, widget.moving ? .25 + .75 * t : 0)));
        }),
      ],
    ],
  ));
}

// ─────────────────────────────────────────────────────────────────────────────
// Game
// ─────────────────────────────────────────────────────────────────────────────

class _Game extends StatelessWidget {
  final TruthDareController c;
  final double width;
  final VoidCallback onRejoin, onLeave;
  const _Game({required this.c, required this.width, required this.onRejoin, required this.onLeave});

  @override
  Widget build(BuildContext context) {
    final wide = width >= _wide, roomy = width >= _tablet;

    final header = Row(children: [
      _StatusPill(online: c.partnerOnline, onLongPress: kDebugMode ? c.debugTogglePartner : null),
      const SizedBox(width: AppSpacing.md),
      Expanded(child: Text.rich(TextSpan(children: [
        const TextSpan(text: 'With '),
        TextSpan(text: c.partnerName, style: AppText.labelLarge.copyWith(color: AppColors.text)),
        TextSpan(text: '  ·  Round ${c.round}'),
      ]), textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: AppText.bodySmall)),
    ]);

    final banner = AnimatedSize(duration: AppDurations.base, curve: Curves.easeOutCubic,
      child: c.partnerOnline ? const SizedBox(width: double.infinity)
          : Padding(padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: _OfflineBanner(name: c.partnerName, onRejoin: onRejoin)));

    final play = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _PromptCard(c: c, roomy: roomy),
      const SizedBox(height: AppSpacing.lg),
      _TurnLine(c: c),
      const SizedBox(height: AppSpacing.md),
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: _pickMaxWidth),
        child: Row(children: [
          for (final k in TdKind.values) ...[
            if (k != TdKind.values.first) const SizedBox(width: AppSpacing.md),
            Expanded(child: _PickButton(kind: k, height: roomy ? 64 : 56,
                onTap: c.canPick ? () => c.pick(k) : null)),
          ],
        ]))),
    ]);

    final settings = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (wide) ...[Text('Category', style: AppText.labelLarge), const SizedBox(height: AppSpacing.sm)],
      _ChipWrap(wide: wide, children: [
        for (final cat in TdCategory.values) _Chip(emoji: cat.emoji, label: cat.label,
            selected: cat == c.category, color: AppColors.primary, onTap: () => c.setCategory(cat)),
      ]),
      SizedBox(height: wide ? AppSpacing.xl : AppSpacing.mdSm),
      if (wide) ...[Text('Intensity', style: AppText.labelLarge), const SizedBox(height: AppSpacing.sm)],
      _ChipWrap(wide: wide, children: [
        for (final lvl in TdIntensity.values) _Chip(emoji: lvl.emoji, label: lvl.label,
            selected: lvl == c.intensity, color: AppColors.primary, onTap: () => c.setIntensity(lvl)),
      ]),
      const SizedBox(height: AppSpacing.md),
      AnimatedSwitcher(duration: AppDurations.fast, child: Text(c.intensity.blurb, key: ValueKey(c.intensity),
          textAlign: wide ? TextAlign.left : TextAlign.center,
          style: AppText.bodyMedium.copyWith(color: AppColors.muted))),
      const SizedBox(height: AppSpacing.xl),
      Align(alignment: wide ? Alignment.centerLeft : Alignment.center,
        child: AppButton('Leave game', icon: Icons.arrow_back_rounded, variant: AppButtonVariant.ghost,
            expanded: false, onPressed: onLeave)),
    ]);

    if (wide) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        header, banner,
        const SizedBox(height: AppSpacing.xl),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: play),
          const SizedBox(width: AppSpacing.xl),
          Expanded(flex: 2, child: GlassCard(child: settings)),
        ]),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      header, banner,
      const SizedBox(height: AppSpacing.lg),
      play,
      const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.xl), child: Divider()),
      settings,
    ]);
  }
}

class _StatusPill extends StatelessWidget {
  final bool online;
  final VoidCallback? onLongPress;
  const _StatusPill({required this.online, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final color = online ? AppColors.success : AppColors.muted;
    return GestureDetector(onLongPress: onLongPress, child: AnimatedContainer(
      duration: AppDurations.base,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mdSm, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: AppSpacing.sm),
        Text(online ? 'CONNECTED' : 'PARTNER OFFLINE',
            style: AppText.labelMedium.copyWith(color: color, letterSpacing: 1.2)),
      ])));
  }
}

class _OfflineBanner extends StatelessWidget {
  final String name;
  final VoidCallback onRejoin;
  const _OfflineBanner({required this.name, required this.onRejoin});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: AppColors.warning.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: AppColors.warning.withValues(alpha: .45)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text.rich(TextSpan(children: [
        TextSpan(text: '$name left the game. ', style: AppText.labelLarge.copyWith(fontSize: 16)),
        TextSpan(text: 'It’s paused — ask them back and you’ll pick straight up where you left off. '
            'You go first when they return.', style: AppText.bodyLarge.copyWith(color: AppColors.muted)),
      ])),
      const SizedBox(height: AppSpacing.md),
      AppButton('Ask $name to rejoin', icon: Icons.notifications_active_rounded, variant: AppButtonVariant.outline,
          expanded: false, onPressed: onRejoin),
    ]));
}

class _PromptCard extends StatelessWidget {
  final TruthDareController c;
  final bool roomy;
  const _PromptCard({required this.c, required this.roomy});

  @override
  Widget build(BuildContext context) {
    final p = c.prompt;
    return GlassCard(
      padding: EdgeInsets.all(roomy ? AppSpacing.xxl : AppSpacing.xl),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: roomy ? 260 : 200),
        child: AnimatedSwitcher(
          duration: AppDurations.slow,
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, a) => FadeTransition(opacity: a,
              child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(a), child: child)),
          child: p == null
              ? SizedBox(key: const ValueKey('empty'), height: roomy ? 260 : 200, width: double.infinity,
                  child: Center(child: Text('You’re both in.\n${c.myTurn ? 'You go' : '${c.partnerName} goes'} first — pick Truth or Dare.',
                      textAlign: TextAlign.center, style: AppText.bodyLarge.copyWith(color: AppColors.muted))))
              : Column(key: ValueKey(p), crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
                    _Tag(p.kind.label, icon: p.kind.icon, color: p.kind.tint),
                    _Tag(p.intensity.label),
                    _Tag(p.forMe ? 'You' : c.partnerName),
                  ]),
                  SizedBox(height: roomy ? AppSpacing.section : AppSpacing.xxl),
                  Text(p.text, style: roomy ? AppText.h1 : AppText.h2),
                ]),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? color;
  const _Tag(this.label, {this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mdSm, vertical: 6),
      decoration: BoxDecoration(
        color: color?.withValues(alpha: .1) ?? AppColors.secondary,
        borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: AppSpacing.xs)],
        Text(label.toUpperCase(), style: AppText.labelSmall.copyWith(color: fg, letterSpacing: 1.2)),
      ]));
  }
}

class _TurnLine extends StatelessWidget {
  final TruthDareController c;
  const _TurnLine({required this.c});

  @override
  Widget build(BuildContext context) {
    final muted = AppText.bodyLarge.copyWith(color: AppColors.muted);
    final bold = AppText.labelLarge.copyWith(fontSize: 16);
    final InlineSpan line;
    if (!c.partnerOnline) {
      line = TextSpan(text: 'Waiting for ${c.partnerName} to rejoin…', style: muted);
    } else if (c.myTurn) {
      line = TextSpan(style: AppText.bodyLarge, children: [
        const TextSpan(text: 'Your turn, '),
        TextSpan(text: c.myName, style: bold),
        const TextSpan(text: ' — pick Truth or Dare.'),
      ]);
    } else {
      line = TextSpan(style: muted, children: [
        TextSpan(text: c.partnerName, style: bold.copyWith(color: AppColors.muted)),
        const TextSpan(text: ' is choosing…'),
      ]);
    }
    return AnimatedSwitcher(duration: AppDurations.fast,
        child: Text.rich(line, key: ValueKey('${c.partnerOnline}${c.myTurn}'), textAlign: TextAlign.center));
  }
}

class _PickButton extends StatefulWidget {
  final TdKind kind;
  final double height;
  final VoidCallback? onTap;
  const _PickButton({required this.kind, required this.height, this.onTap});
  @override
  State<_PickButton> createState() => _PickButtonState();
}

class _PickButtonState extends State<_PickButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final k = widget.kind, enabled = widget.onTap != null;
    final shape = BorderRadius.circular(AppRadius.pill);
    return Semantics(button: true, enabled: enabled, label: k.label,
      child: AnimatedOpacity(duration: AppDurations.base, opacity: enabled ? 1 : .4,
        child: AnimatedScale(duration: AppDurations.fast, scale: _down ? .96 : 1,
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(borderRadius: shape,
              gradient: LinearGradient(colors: k.gradient),
              boxShadow: enabled ? [BoxShadow(color: k.tint.withValues(alpha: .3), blurRadius: 20,
                  offset: const Offset(0, 8))] : null),
            child: Material(type: MaterialType.transparency, child: InkWell(
              borderRadius: shape,
              onTap: widget.onTap,
              onHighlightChanged: (v) { if (enabled) setState(() => _down = v); },
              splashColor: AppColors.onPrimary.withValues(alpha: .15),
              highlightColor: AppColors.onPrimary.withValues(alpha: .05),
              child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(k.icon, color: AppColors.onPrimary, size: 22),
                const SizedBox(width: AppSpacing.sm),
                Flexible(child: Text(k.label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: AppText.h4.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.w700,
                        letterSpacing: 1.5))),
              ]))))))));
  }
}

class _ChipWrap extends StatelessWidget {
  final bool wide;
  final List<Widget> children;
  const _ChipWrap({required this.wide, required this.children});
  @override
  Widget build(BuildContext context) => Wrap(alignment: wide ? WrapAlignment.start : WrapAlignment.center,
      spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: children);
}

class _Chip extends StatelessWidget {
  final String emoji, label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _Chip({required this.emoji, required this.label, required this.selected, required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(AppRadius.pill);
    return Semantics(button: true, selected: selected, label: label,
      child: AnimatedContainer(
        duration: AppDurations.base,
        decoration: BoxDecoration(
          color: selected ? color : AppColors.glass,
          borderRadius: shape,
          border: Border.all(color: selected ? color : AppColors.border),
          boxShadow: selected ? [BoxShadow(color: color.withValues(alpha: .25), blurRadius: 16,
              offset: const Offset(0, 6))] : null),
        child: Material(type: MaterialType.transparency, child: InkWell(
          borderRadius: shape, onTap: onTap,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.mdSm),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(emoji, style: AppText.bodyLarge),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: AppText.labelLarge.copyWith(color: selected ? AppColors.onPrimary : AppColors.text))),
            ])))),
      ));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Small shared bits
// ─────────────────────────────────────────────────────────────────────────────

TextStyle _titleStyle(double width) => width >= _wide
    ? AppText.displayLarge
    : width >= _tablet ? AppText.displayMedium : AppText.displaySmall;

class _Eyebrow extends StatelessWidget {
  final String text;
  const _Eyebrow(this.text);
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.play_arrow_rounded, size: 18, color: AppColors.ruby),
    const SizedBox(width: AppSpacing.xs),
    Text(text.toUpperCase(), style: AppText.labelMedium.copyWith(color: AppColors.ruby, letterSpacing: 1.6)),
  ]);
}

/// A softly pulsing dot for "waiting" states; holds still when animations are off.
class _PulseDot extends StatefulWidget {
  final Color color;
  const _PulseDot({required this.color});
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _a.value = 1 : _a.repeat(reverse: true);
  }

  @override
  void dispose() { _a.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: .35, end: 1.0).animate(_a),
    child: Container(width: 10, height: 10, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)));
}
