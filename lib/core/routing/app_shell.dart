import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_extensions.dart';
import '../../features/profile/application/update_controller.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/update_banner.dart';
import 'routes.dart';

/// Holds the four tabbed sections and the bottom bar. Scan is the fifth item
/// but is pushed over the shell rather than being a tab, because the design
/// hides the nav on the scanner.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();

  /// Profile is the last tab.
  static const _profileBranch = 3;

  static List<NavDestination> _destinations(BuildContext context) => [
    NavDestination(label: context.l10n.navLibrary, icon: AppIcons.navLibrary),
    NavDestination(label: context.l10n.navReading, icon: AppIcons.navReading),
    NavDestination(
      label: context.l10n.navScan,
      icon: AppIcons.barcode,
      promoted: true,
    ),
    NavDestination(label: context.l10n.navWishlist, icon: AppIcons.navWishlist),
    NavDestination(label: context.l10n.navProfile, icon: AppIcons.navProfile),
  ];

  /// Nav index 2 is Scan; branch indexes skip it.
  static int _branchToNav(int branch) => branch >= 2 ? branch + 1 : branch;
  static int? _navToBranch(int nav) => switch (nav) {
    2 => null,
    < 2 => nav,
    _ => nav - 1,
  };
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    // A quiet check, at most once a day. It never blocks the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !ref.read(updateSupportedProvider)) return;
      ref.read(updateControllerProvider.notifier).checkIfDue();
    });
  }

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final update = ref.watch(updateControllerProvider);
    final supported = ref.watch(updateSupportedProvider);
    final available = supported && update is UpdateAvailable;

    return Scaffold(
      backgroundColor: AppColors.paper,
      extendBody: true,
      body: Column(
        children: [
          if (available)
            SafeArea(
              bottom: false,
              child: UpdateBanner(
                version: update.release.versionName,
                onTap: () => navigationShell.goBranch(AppShell._profileBranch),
              ),
            ),
          Expanded(
            // The banner already covers the status bar; pages must not add
            // that space a second time.
            child: MediaQuery.removePadding(
              context: context,
              removeTop: available,
              child: navigationShell,
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        destinations: AppShell._destinations(context),
        currentIndex: AppShell._branchToNav(navigationShell.currentIndex),
        onSelected: (index) {
          final branch = AppShell._navToBranch(index);
          if (branch == null) {
            context.push(Routes.scanner);
            return;
          }
          navigationShell.goBranch(
            branch,
            // Tapping the active tab returns to the top of that section.
            initialLocation: branch == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
