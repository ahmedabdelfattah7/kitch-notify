import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/breakpoints.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../session/presentation/cubit/session_cubit.dart';
import '../cubit/home_layout_cubit.dart';
import '../nav_destinations.dart';
import '../widgets/app_side_panel.dart';
import '../widgets/home_top_bar.dart';

/// The signed-in shell: the dark side panel plus the active branch.
///
/// At ≥ [Breakpoints.desktop] the panel is pinned (and collapsible to a
/// rail); below it the panel moves into a drawer.
class HomeLayoutPage extends StatelessWidget {
  const HomeLayoutPage({
    super.key,
    required this.navigationShell,
    this.environment,
  });

  final StatefulNavigationShell navigationShell;

  /// Build environment shown as a badge (`dev`, `preview`); null in prod.
  final String? environment;

  void _goBranch(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.select<SessionCubit, bool>(
      (cubit) => switch (cubit.state) {
        SessionSignedIn(:final member) => member.isAdmin,
        _ => false,
      },
    );
    final isDesktop = MediaQuery.sizeOf(context).width >= Breakpoints.desktop;
    final shell = _ShellData(
      navigationShell: navigationShell,
      currentIndex: navigationShell.currentIndex,
      isAdmin: isAdmin,
      environment: environment,
      onSelect: _goBranch,
    );

    return BlocProvider(
      create: (_) => HomeLayoutCubit(),
      child: isDesktop ? _DesktopShell(shell) : _MobileShell(shell),
    );
  }
}

/// What both layouts need, bundled to keep constructors short.
final class _ShellData {
  const _ShellData({
    required this.navigationShell,
    required this.currentIndex,
    required this.isAdmin,
    required this.environment,
    required this.onSelect,
  });

  final StatefulNavigationShell navigationShell;
  final int currentIndex;
  final bool isAdmin;
  final String? environment;
  final ValueChanged<int> onSelect;

  String title(BuildContext context) =>
      navDestinationsInOrder[currentIndex].label(AppLocalizations.of(context));
}

class _DesktopShell extends StatelessWidget {
  const _DesktopShell(this.shell);

  final _ShellData shell;

  @override
  Widget build(BuildContext context) {
    final collapsed = context.watch<HomeLayoutCubit>().state;
    return Scaffold(
      body: Row(
        children: [
          AppSidePanel(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: shell.onSelect,
            isAdmin: shell.isAdmin,
            collapsed: collapsed,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HomeTopBar(
                  title: shell.title(context),
                  leadingIcon: collapsed ? Icons.menu_open : Icons.menu,
                  onLeadingPressed: context
                      .read<HomeLayoutCubit>()
                      .toggleSidebar,
                  environment: shell.environment,
                ),
                Expanded(child: shell.navigationShell),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileShell extends StatelessWidget {
  const _MobileShell(this.shell);

  final _ShellData shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        width: AppSidePanel.width,
        child: AppSidePanel(
          selectedIndex: shell.currentIndex,
          isAdmin: shell.isAdmin,
          onDestinationSelected: (index) {
            Navigator.of(context).pop(); // close the drawer first
            shell.onSelect(index);
          },
        ),
      ),
      body: Builder(
        builder: (context) => Column(
          children: [
            HomeTopBar(
              title: shell.title(context),
              leadingIcon: Icons.menu,
              onLeadingPressed: Scaffold.of(context).openDrawer,
              environment: shell.environment,
            ),
            Expanded(child: shell.navigationShell),
          ],
        ),
      ),
    );
  }
}
