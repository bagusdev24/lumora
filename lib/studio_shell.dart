import 'package:material_ui/material_ui.dart';

import 'design_system/lumora_components.dart';
import 'design_system/lumora_theme.dart';
import 'discovery/discovery_widgets.dart';
import 'discovery/global_search.dart';
import 'discovery/home_dashboard.dart';
import 'guest_profile.dart';
import 'l10n/generated/app_localizations.dart';
import 'preferences.dart';
import 'projects/project_screens.dart';
import 'projects/project_services.dart';
import 'studios/studio_directory.dart';

enum _Destination {
  workspace,
  studios,
  projects,
  profile;

  LumoraNavItem item(AppLocalizations l10n) => switch (this) {
    _Destination.workspace => LumoraNavItem(
      l10n.homeNav,
      Icons.home_outlined,
      Icons.home,
    ),
    _Destination.studios => LumoraNavItem(
      l10n.studiosNav,
      Icons.grid_view_outlined,
      Icons.grid_view_rounded,
    ),
    _Destination.projects => LumoraNavItem(
      l10n.projectsNav,
      Icons.folder_open_outlined,
      Icons.folder,
    ),
    _Destination.profile => LumoraNavItem(
      l10n.profileNav,
      Icons.person_outline,
      Icons.person,
    ),
  };
}

class StudioShell extends StatefulWidget {
  const StudioShell({
    super.key,
    required this.preferences,
    required this.saving,
    required this.saveFailed,
    required this.sessionOnly,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });

  final AppPreferences preferences;
  final bool saving;
  final bool saveFailed;
  final bool sessionOnly;
  final ValueChanged<ThemeMode> onThemeChanged;
  final ValueChanged<String> onLanguageChanged;

  @override
  State<StudioShell> createState() => _StudioShellState();
}

class _StudioShellState extends State<StudioShell> {
  _Destination _destination = _Destination.workspace;
  final _visited = {_Destination.workspace};

  ValueNotifier<int>? _projectsRequests;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final requests = ProjectServices.read(context)?.projectsRequests;
    if (requests == _projectsRequests) return;
    _projectsRequests?.removeListener(_showProjects);
    _projectsRequests = requests?..addListener(_showProjects);
  }

  void _showProjects() => _select(_Destination.projects.index);

  @override
  void dispose() {
    _projectsRequests?.removeListener(_showProjects);
    super.dispose();
  }

  void _select(int index) {
    if (_destination.index == index) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _destination = _Destination.values[index];
      _visited.add(_destination);
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _destination == _Destination.workspace,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _select(_Destination.workspace.index);
    },
    child: LayoutBuilder(
      builder: (context, constraints) {
        final l10n = AppLocalizations.of(context)!;
        final items = [
          for (final destination in _Destination.values) destination.item(l10n),
        ];
        final useRail =
            constraints.maxWidth >= 600 && constraints.maxHeight >= 400;
        void explore() => _select(_Destination.studios.index);

        final content = SafeArea(
          top: false,
          left: !useRail,
          bottom: useRail,
          child: IndexedStack(
            index: _destination.index,
            sizing: StackFit.expand,
            children: [
              HomeDashboard(
                onExploreStudios: explore,
                onOpenProjects: () => _select(_Destination.projects.index),
              ),
              if (_visited.contains(_Destination.studios))
                const StudioDirectory()
              else
                const SizedBox.shrink(),
              if (_visited.contains(_Destination.projects))
                const ProjectsPage()
              else
                const SizedBox.shrink(),
              if (_visited.contains(_Destination.profile))
                _Page(
                  child: GuestProfile(
                    themeMode: widget.preferences.themeMode,
                    saving: widget.saving,
                    saveFailed: widget.saveFailed,
                    sessionOnly: widget.sessionOnly,
                    onThemeChanged: widget.onThemeChanged,
                    onLanguageChanged: widget.onLanguageChanged,
                  ),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        );

        return Scaffold(
          appBar: LumoraAppBar(
            title: const LumoraWordmark(),
            actions: [
              LumoraIconButton(
                icon: Icons.search,
                label: l10n.globalSearch,
                onPressed: () => openDiscovery(
                  context,
                  (_) => const GlobalDiscoverySearch(),
                ),
              ),
              if (_destination != _Destination.profile)
                LumoraIconButton(
                  icon: Icons.person_outline,
                  label: l10n.profileNav,
                  onPressed: () => _select(_Destination.profile.index),
                ),
            ],
          ),
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (useRail) ...[
                SafeArea(
                  top: false,
                  right: false,
                  child: NavigationRail(
                    minWidth: 106,
                    scrollable: true,
                    labelType: NavigationRailLabelType.all,
                    useIndicator: true,
                    selectedIndex: _destination.index,
                    onDestinationSelected: _select,
                    destinations: [
                      for (final item in items)
                        NavigationRailDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(item.selectedIcon),
                          label: Text(item.label),
                        ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(key: const ValueKey('tab-content'), child: content),
            ],
          ),
          bottomNavigationBar: useRail
              ? null
              : LumoraBottomNavigation(
                  items: items,
                  selectedIndex: _destination.index,
                  onSelected: _select,
                ),
        );
      },
    ),
  );
}

class _Page extends StatelessWidget {
  const _Page({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        constraints.maxWidth >= 480 ? LumoraSpacing.xl : LumoraSpacing.md,
        LumoraSpacing.md,
        constraints.maxWidth >= 480 ? LumoraSpacing.xl : LumoraSpacing.md,
        LumoraSpacing.xxl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}
