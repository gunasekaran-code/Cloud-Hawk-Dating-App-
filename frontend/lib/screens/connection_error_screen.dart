import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../l10n/match_text.dart';
import '../services/connection_monitor.dart';
import '../services/haptics.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/buttons.dart';
import '../widgets/connection_art.dart';
import '../widgets/profile_bits.dart';
import '../widgets/states.dart';
import '../widgets/verification_widgets.dart';

/// Wraps the whole app: while [connectionMonitor] reports a problem, the matching
/// connection error page covers the screen; it fades away once things work again.
class ConnectionGate extends StatefulWidget {
  final Widget child;
  const ConnectionGate({super.key, required this.child});
  @override
  State<ConnectionGate> createState() => _ConnectionGateState();
}

class _ConnectionGateState extends State<ConnectionGate> {
  ConnectionProblem? _shown;

  @override
  void initState() {
    super.initState();
    connectionMonitor.addListener(_onChange);
    _shown = connectionMonitor.problem;
  }

  @override
  void dispose() {
    connectionMonitor.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    final now = connectionMonitor.problem;
    if (now == _shown) return;
    final recovered = _shown != null && now == null;
    setState(() => _shown = now);
    if (recovered) showToast(context, context.l10n.backOnline, type: ToastType.success);
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
    widget.child,
    Positioned.fill(child: AnimatedSwitcher(
      duration: AppDurations.base,
      child: _shown == null
          ? const SizedBox.shrink()
          : ConnectionErrorView(key: ValueKey(_shown), problem: _shown!, detail: connectionMonitor.detail,
              onRetry: connectionMonitor.retry),
    )),
  ]);
}

/// The full-screen "You're offline" / "We can't reach Amour" page.
class ConnectionErrorView extends StatefulWidget {
  final ConnectionProblem problem;
  /// Server message, shown only in debug builds.
  final String? detail;
  /// Completes with true when the connection works again.
  final Future<bool> Function() onRetry;
  const ConnectionErrorView({super.key, required this.problem, required this.onRetry, this.detail});
  @override
  State<ConnectionErrorView> createState() => _ConnectionErrorViewState();
}

class _ConnectionErrorViewState extends State<ConnectionErrorView> {
  bool _retrying = false;

  Future<void> _retry() async {
    final l = context.l10n;
    Haptics.light();
    setState(() => _retrying = true);
    final ok = await widget.onRetry();
    if (!mounted) return;
    setState(() => _retrying = false);
    if (!ok) {
      showToast(context, widget.problem == ConnectionProblem.offline ? l.stillOffline : l.stillServerDown,
          type: ToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, offline = widget.problem == ConnectionProblem.offline;
    final short = MediaQuery.sizeOf(context).height < 640;
    return Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConnectionArt(problem: widget.problem, size: short ? 170 : 230),
          SizedBox(height: short ? AppSpacing.lg : AppSpacing.xl),
          Text(offline ? l.offlineTitle : l.serverErrorTitle,
              style: AppText.displaySmall, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(offline ? l.offlineBody : l.serverErrorBody,
              style: AppText.bodyLarge.copyWith(color: AppColors.muted), textAlign: TextAlign.center),
          if (offline) ...[
            const SizedBox(height: AppSpacing.xl),
            AppCard(child: Column(children: [
              VerificationTip(Icons.wifi_rounded, l.offlineTipData, color: AppColors.primary),
              VerificationTip(Icons.airplanemode_inactive_rounded, l.offlineTipAirplane, color: AppColors.primary),
            ])),
          ],
          if (kDebugMode && !offline && widget.detail != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(widget.detail!, style: AppText.bodySmall, textAlign: TextAlign.center),
          ],
          SizedBox(height: short ? AppSpacing.xl : AppSpacing.xxl),
          AppButton(l.tryAgain, icon: Icons.refresh_rounded, loading: _retrying, onPressed: _retry),
        ],
      )),
    ))));
  }
}
