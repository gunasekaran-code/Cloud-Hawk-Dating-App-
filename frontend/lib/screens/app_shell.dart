import 'package:flutter/material.dart';
import '../data/location_store.dart';
import '../services/haptics.dart';
import '../l10n/match_text.dart';
import '../widgets/app_navbar.dart';
import 'discover_screen.dart';
import 'location_permission_screen.dart';
import 'matches_screen.dart';
import 'my_profile_screen.dart';

/// The selected bottom tab; screens deeper in the stack can switch it (e.g. back to Discover).
final shellTab = ValueNotifier(0);

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}
class _AppShellState extends State<AppShell> {
  int get i => shellTab.value;
  @override
  void initState() {
    super.initState();
    shellTab.value = 0;
    shellTab.addListener(_onTab);
    WidgetsBinding.instance.addPostFrameCallback((_) => _askForLocationOnce());
  }

  /// Discover sorts by distance, so explain and ask for location once per session.
  Future<void> _askForLocationOnce() async {
    await locationStore.refresh();
    if (!mounted || locationStore.granted || locationStore.prompted) return;
    locationStore.prompted = true;
    Navigator.push(context, MaterialPageRoute(builder: (_) => const LocationPermissionScreen()));
  }

  @override
  void dispose() {
    shellTab.removeListener(_onTab);
    super.dispose();
  }

  void _onTab() => setState(() {});

  void _select(int k) {
    if (k == i) return;
    Haptics.selection();
    shellTab.value = k;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      // Tabs lay out above the floating bar (via SafeArea) while the glass shows the backdrop through it.
      extendBody: true,
      body: IndexedStack(index: i, children: const [
        DiscoverScreen(), MatchesScreen(), MatchesScreen(chatsOnly: true), MyProfileScreen()]),
      bottomNavigationBar: AppNavBar(currentIndex: i, onSelected: _select, items: [
        AppNavItem(icon: Icons.auto_awesome_outlined, activeIcon: Icons.auto_awesome_rounded, label: l.tabDiscover),
        AppNavItem(icon: Icons.favorite_outline_rounded, activeIcon: Icons.favorite_rounded, label: l.tabMatches),
        AppNavItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: l.tabChats),
        AppNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: l.tabProfile),
      ]),
    );
  }
}
