import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/match_text.dart';
import '../services/app_status_service.dart';
import '../services/haptics.dart';
import '../services/reload/reload.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/buttons.dart';
import '../widgets/connection_art.dart';
import '../widgets/states.dart';

/// Wraps the whole app: maintenance or a too-old version covers everything; a newer
/// optional version is offered once per session in a sheet.
class AppStatusGate extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState>? navigatorKey;
  const AppStatusGate({super.key, required this.child, this.navigatorKey});
  @override
  State<AppStatusGate> createState() => _AppStatusGateState();
}

class _AppStatusGateState extends State<AppStatusGate> {
  @override
  void initState() {
    super.initState();
    appStatus.addListener(_onChange);
  }

  @override
  void dispose() {
    appStatus.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    setState(() {});
    if (appStatus.softUpdateAvailable && !appStatus.softUpdateHandled) {
      appStatus.softUpdateHandled = true;
      final ctx = widget.navigatorKey?.currentContext;
      if (ctx != null) WidgetsBinding.instance.addPostFrameCallback((_) => showSoftUpdateSheet(ctx));
    }
  }

  @override
  Widget build(BuildContext context) {
    final block = appStatus.block;
    return Stack(children: [
      widget.child,
      Positioned.fill(child: AnimatedSwitcher(
        duration: AppDurations.base,
        child: block == null ? const SizedBox.shrink() : AppBlockView(key: ValueKey(block), block: block),
      )),
    ]);
  }
}

/// Opens the store page (or reloads the page on web) to get the newest version.
Future<void> openUpdate(BuildContext context) async {
  Haptics.light();
  if (kIsWeb) {
    reloadPage();
    return;
  }
  final s = appStatus.status;
  final ios = defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS;
  final url = ios ? (s.iosUrl ?? StoreLinks.ios) : (s.androidUrl ?? StoreLinks.android);
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) showToast(context, context.l10n.updateOpenFailed, type: ToastType.error);
}

/// Full-screen "We'll be right back" / "Time to update".
class AppBlockView extends StatefulWidget {
  final AppBlock block;
  const AppBlockView({super.key, required this.block});
  @override
  State<AppBlockView> createState() => _AppBlockViewState();
}

class _AppBlockViewState extends State<AppBlockView> {
  bool _checking = false;

  Future<void> _checkAgain() async {
    Haptics.light();
    setState(() => _checking = true);
    await appStatus.refresh();
    if (!mounted) return;
    setState(() => _checking = false);
    if (appStatus.block == AppBlock.maintenance) showToast(context, context.l10n.stillMaintenance);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, s = appStatus.status, maintenance = widget.block == AppBlock.maintenance;
    final short = MediaQuery.sizeOf(context).height < 640;
    final until = s.maintenanceUntil;
    return Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppStatusArt(block: widget.block, size: short ? 170 : 230),
          SizedBox(height: short ? AppSpacing.lg : AppSpacing.xl),
          Text(maintenance ? l.maintenanceTitle : l.updateTitle,
              style: AppText.displaySmall, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(maintenance ? (s.maintenanceMessage ?? l.maintenanceBody) : l.updateBody,
              style: AppText.bodyLarge.copyWith(color: AppColors.muted), textAlign: TextAlign.center),
          if (maintenance && until != null && until.isAfter(DateTime.now())) ...[
            const SizedBox(height: AppSpacing.md),
            _Pill(icon: Icons.schedule_rounded,
                text: l.maintenanceUntil(MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(until)))),
          ],
          if (!maintenance && s.minVersion != null) ...[
            const SizedBox(height: AppSpacing.md),
            _Pill(icon: Icons.info_outline_rounded,
                text: l.versionInfo(appStatus.version, s.latestVersion ?? s.minVersion!)),
          ],
          SizedBox(height: short ? AppSpacing.xl : AppSpacing.xxl),
          maintenance
              ? AppButton(l.checkAgain, icon: Icons.refresh_rounded, loading: _checking, onPressed: _checkAgain)
              : AppButton(l.updateNow, icon: Icons.system_update_rounded, onPressed: () => openUpdate(context)),
        ],
      )),
    ))));
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Pill({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mdSm, vertical: 6),
    decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadius.pill)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 16, color: AppColors.primary),
      const SizedBox(width: AppSpacing.xs),
      Flexible(child: Text(text, style: AppText.labelMedium.copyWith(color: AppColors.primary))),
    ]));
}

/// "A new version of Amour is here" — optional, shown once per session.
Future<void> showSoftUpdateSheet(BuildContext context) => showModalBottomSheet(context: context,
  builder: (sheet) {
    final l = sheet.l10n;
    return SafeArea(child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.lg),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const AppStatusArt(block: AppBlock.update, size: 140),
        const SizedBox(height: AppSpacing.md),
        Text(l.softUpdateTitle, style: AppText.h3, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xs),
        Text(l.softUpdateBody, style: AppText.bodyMedium.copyWith(color: AppColors.muted), textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xl),
        AppButton(l.updateNow, icon: Icons.system_update_rounded, onPressed: () {
          Navigator.pop(sheet);
          openUpdate(context);
        }),
        const SizedBox(height: AppSpacing.sm),
        AppButton(l.notNow, variant: AppButtonVariant.ghost, onPressed: () => Navigator.pop(sheet)),
      ])));
  });
