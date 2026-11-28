import 'package:flutter/material.dart';
import '../data/location_store.dart';
import '../l10n/match_text.dart';
import '../services/haptics.dart';
import '../services/location_service.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/buttons.dart';
import '../widgets/profile_bits.dart';
import '../widgets/states.dart';
import '../widgets/verification_widgets.dart';

/// Explains why Amour wants location, then asks. When access is blocked or the device's
/// location is off, sends the member to Settings and picks up automatically on return.
/// Pops with true once location is on.
class LocationPermissionScreen extends StatefulWidget {
  const LocationPermissionScreen({super.key});
  @override
  State<LocationPermissionScreen> createState() => _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends State<LocationPermissionScreen> with WidgetsBindingObserver {
  bool _busy = false;
  /// Location was off when this screen opened, so turning it on here closes the screen.
  late final bool _wasOff = !locationStore.granted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (locationStore.access == null) locationStore.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Back from Settings: check again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) locationStore.refresh().then(_handle);
  }

  Future<void> _allow() async {
    setState(() => _busy = true);
    final access = await locationStore.request();
    if (!mounted) return;
    setState(() => _busy = false);
    if (access == LocationAccess.denied) {
      Haptics.error();
      showToast(context, context.l10n.locationDeniedToast, type: ToastType.error);
    }
    _handle(access);
  }

  void _handle(LocationAccess access) {
    if (!mounted || access != LocationAccess.granted || !_wasOff) return;
    showToast(context, context.l10n.locationEnabledToast, type: ToastType.success);
    Navigator.maybePop(context, true);
  }

  Future<void> _openSettings(LocationAccess access) async {
    if (!await LocationService.openSettings(access) && mounted) {
      showToast(context, context.l10n.locationBlockedBody);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: locationStore, builder: (context, _) {
    final l = context.l10n, access = locationStore.access ?? LocationAccess.denied;

    final (IconData icon, String title, String body) = switch (access) {
      LocationAccess.granted => (Icons.location_on_rounded, l.locationOnTitle, l.locationOnBody),
      LocationAccess.denied => (Icons.location_on_outlined, l.locationTitle, l.locationBody),
      LocationAccess.blocked => (Icons.location_off_outlined, l.locationBlockedTitle, l.locationBlockedBody),
      LocationAccess.serviceOff => (Icons.location_disabled_rounded, l.locationServiceOffTitle, l.locationServiceOffBody),
    };

    final tips = switch (access) {
      LocationAccess.blocked || LocationAccess.serviceOff => [
          VerificationTip(Icons.settings_outlined, l.locationStepOpen, color: AppColors.primary),
          VerificationTip(Icons.toggle_on_outlined,
              access == LocationAccess.serviceOff ? l.locationStepServices : l.locationStepAllow,
              color: AppColors.primary),
          VerificationTip(Icons.keyboard_return_rounded, l.locationStepReturn, color: AppColors.primary),
        ],
      _ => [
          VerificationTip(Icons.my_location_rounded, l.locationTipApprox, color: AppColors.primary),
          VerificationTip(Icons.visibility_off_outlined, l.locationTipHidden, color: AppColors.primary),
          VerificationTip(Icons.phone_iphone_rounded, l.locationTipInUse, color: AppColors.primary),
        ],
    };

    final actions = switch (access) {
      LocationAccess.denied => [
          AppButton(l.locationAllow, icon: Icons.location_on_outlined, loading: _busy, onPressed: _allow),
          AppButton(l.notNow, variant: AppButtonVariant.ghost, onPressed: () => Navigator.maybePop(context)),
        ],
      LocationAccess.blocked || LocationAccess.serviceOff => [
          AppButton(l.openSettings, icon: Icons.settings_outlined, onPressed: () => _openSettings(access)),
          AppButton(l.notNow, variant: AppButtonVariant.ghost, onPressed: () => Navigator.maybePop(context)),
        ],
      LocationAccess.granted => [
          AppButton(l.done, onPressed: () => Navigator.maybePop(context, true)),
          AppButton(l.openSettings, variant: AppButtonVariant.ghost, onPressed: () => _openSettings(access)),
        ],
    };

    return VerificationPage(actions: actions, children: [
      const SizedBox(height: AppSpacing.xl),
      // The illustration stands for "location on / ask"; blocked and off keep their icons.
      if (access == LocationAccess.denied || access == LocationAccess.granted)
        Center(child: Image.asset('assets/images/location.webp', width: 180, height: 180,
            cacheWidth: 540, filterQuality: FilterQuality.medium))
      else
        VerificationIcon(icon: icon),
      const SizedBox(height: AppSpacing.xl),
      Text(title, style: AppText.displaySmall, textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.sm),
      Text(body, style: AppText.bodyLarge.copyWith(color: AppColors.muted), textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.xl),
      AppCard(child: Column(children: tips)),
    ]);
  });
}

/// Slim card shown on Discover while location is off.
class LocationBanner extends StatelessWidget {
  const LocationBanner({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: locationStore, builder: (context, _) {
    if (!locationStore.needsAttention) return const SizedBox.shrink();
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.sm),
      child: AppCard(padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
        child: Row(children: [
          const Icon(Icons.location_off_outlined, color: AppColors.primary, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(l.locationBanner, style: AppText.bodySmall.copyWith(color: AppColors.text))),
          TextButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const LocationPermissionScreen())),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: Text(l.turnOn, style: AppText.labelMedium.copyWith(color: AppColors.primary))),
        ])),
    );
  });
}
