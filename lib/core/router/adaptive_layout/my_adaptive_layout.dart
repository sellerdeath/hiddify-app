import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/router/adaptive_layout/shell_route_action.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';
import 'package:hiddify/core/widget/one_ui_components.dart';
import 'package:hiddify/features/stats/widget/side_bar_stats_overview.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class MyAdaptiveLayout extends HookConsumerWidget {
  const MyAdaptiveLayout({
    super.key,
    required this.navigationShell,
    required this.isMobileBreakpoint,
    required this.showProfilesAction,
  });

  // managed by go router(Shell Route)
  final StatefulNavigationShell navigationShell;
  final bool isMobileBreakpoint;
  final bool showProfilesAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final actions = _actions(t, showProfilesAction, isMobileBreakpoint);
    final isDesktop = Breakpoint(context).isDesktop();
    final selectedIndex = navigationShell.currentIndex.clamp(0, actions.length - 1);

    // focus switch management
    final primaryFocusHash = useState<int?>(null);
    final navScopeNode = useFocusScopeNode();
    useEffect(() {
      bool handler(KeyEvent event) {
        final arrows = isMobileBreakpoint ? KeyboardConst.verticalArrows : KeyboardConst.horizontalArrows;
        if (!arrows.contains(event.logicalKey)) return false;
        if (event is KeyDownEvent) {
          primaryFocusHash.value = FocusManager.instance.primaryFocus.hashCode;
        } else {
          if (primaryFocusHash.value == FocusManager.instance.primaryFocus.hashCode) {
            if (branchesScope.values.any((node) => node.hasFocus)) {
              navScopeNode.requestFocus();
            } else if (navScopeNode.hasFocus) {
              branchesScope[getNameOfBranch(isMobileBreakpoint, showProfilesAction, navigationShell.currentIndex)]
                  ?.requestFocus();
            }
          }
        }
        return true;
      }

      HardwareKeyboard.instance.addHandler(handler);
      return () {
        HardwareKeyboard.instance.removeHandler(handler);
      };
    }, [isMobileBreakpoint, showProfilesAction, navigationShell.currentIndex]);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final homeIndex = getIndexOfBranch(isMobileBreakpoint, showProfilesAction, 'home');
        if (navigationShell.currentIndex != homeIndex) {
          navigationShell.goBranch(homeIndex);
        } else {
          SystemNavigator.pop();
        }
      },
      child: NotificationListener<NavigationNotification>(
        onNotification: (notification) {
          if (notification.canHandlePop) return false;
          const NavigationNotification(canHandlePop: true).dispatch(context);
          return true;
        },
        child: LiquidGlassBackdrop(
          child: Material(
            color: Colors.transparent,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              extendBody: isMobileBreakpoint,
              body: isMobileBreakpoint
                  ? navigationShell
                  : Row(
                      children: [
                        SafeArea(
                          right: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
                            child: FocusScope(
                              node: navScopeNode,
                              child: _AdaptiveGlassSidebar(
                                actions: actions,
                                selectedIndex: selectedIndex,
                                extended: isDesktop,
                                onSelected: (index) => _onTap(context, index),
                              ),
                            ),
                          ),
                        ),
                        Expanded(child: Semantics(container: true, child: navigationShell)),
                      ],
                    ),
              bottomNavigationBar: isMobileBreakpoint
                  ? FocusScope(
                      node: navScopeNode,
                      child: _LiquidGlassPillNavBar(
                        actions: actions,
                        selectedIndex: selectedIndex,
                        onSelected: (index) => _onTap(context, index),
                        onQuickAdd: () => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  void _onTap(BuildContext context, int index) {
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  List<ShellRouteAction> _actions(Translations t, bool showProfilesAction, bool isMobileBreakpoint) => [
    ShellRouteAction(Icons.power_settings_new_rounded, t.pages.home.title),
    if (showProfilesAction && !isMobileBreakpoint) ShellRouteAction(Icons.view_list_rounded, t.pages.profiles.title),
    ShellRouteAction(Icons.settings_rounded, t.pages.settings.title),
    if (!isMobileBreakpoint) ShellRouteAction(Icons.description_rounded, t.pages.logs.title),
    if (!isMobileBreakpoint) ShellRouteAction(Icons.info_rounded, t.pages.about.title),
  ];
}

class _AdaptiveGlassSidebar extends StatelessWidget {
  const _AdaptiveGlassSidebar({
    required this.actions,
    required this.selectedIndex,
    required this.extended,
    required this.onSelected,
  });

  final List<ShellRouteAction> actions;
  final int selectedIndex;
  final bool extended;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isGlass = context.isLiquidGlass;
    final activeBg = isGlass
        ? (isDark ? Colors.white.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.80))
        : theme.colorScheme.primary.withValues(alpha: isDark ? 0.22 : 0.14);

    final content = SizedBox(
      width: extended ? 228 : 84,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              _SidebarItem(
                action: actions[i],
                selected: i == selectedIndex,
                extended: extended,
                activeBg: activeBg,
                isGlass: isGlass,
                onTap: () => onSelected(i),
              ),
              const Gap(6),
            ],
            if (extended) ...[
              const Spacer(),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 2),
                child: SideBarStatsOverview(),
              ),
            ],
          ],
        ),
      ),
    );

    if (isGlass) {
      return OneUiGlassSurface(
        borderRadius: OneUiRadii.card,
        blurSigma: 30,
        child: Material(color: Colors.transparent, child: content),
      );
    }

    return Material(
      color: OneUiColors.cardColor(theme.brightness),
      borderRadius: BorderRadius.circular(OneUiRadii.card),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.action,
    required this.selected,
    required this.extended,
    required this.activeBg,
    required this.isGlass,
    required this.onTap,
  });

  final ShellRouteAction action;
  final bool selected;
  final bool extended;
  final Color activeBg;
  final bool isGlass;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: extended ? 14 : 8,
            vertical: extended ? 11 : 10,
          ),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            border: selected && isGlass
                ? Border.all(color: OneUiColors.glassBorderColor(theme.brightness))
                : null,
          ),
          child: extended
              ? Row(
                  children: [
                    Icon(action.icon, size: 22, color: fg),
                    const Gap(12),
                    Expanded(
                      child: Text(
                        action.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: fg,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(action.icon, size: 22, color: fg),
                    const Gap(4),
                    Text(
                      action.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: fg,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _LiquidGlassPillNavBar extends StatelessWidget {
  const _LiquidGlassPillNavBar({
    required this.actions,
    required this.selectedIndex,
    required this.onSelected,
    required this.onQuickAdd,
  });

  final List<ShellRouteAction> actions;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isGlass = context.isLiquidGlass;
    final activeBg = isGlass
        ? (isDark ? Colors.white.withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.84))
        : theme.colorScheme.primary.withValues(alpha: isDark ? 0.24 : 0.14);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Center(
          heightFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: OneUiGlassSurface(
                    blurSigma: 14,
                    padding: const EdgeInsets.all(5),
                    child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < actions.length; i++)
                    Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(26),
                          onTap: () => onSelected(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: i == selectedIndex ? activeBg : Colors.transparent,
                              borderRadius: BorderRadius.circular(26),
                              border: i == selectedIndex && isGlass
                                  ? Border.all(color: OneUiColors.glassBorderColor(theme.brightness))
                                  : null,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  actions[i].icon,
                                  size: 22,
                                  color: i == selectedIndex
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    actions[i].title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: i == selectedIndex
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurfaceVariant,
                                      fontWeight: i == selectedIndex ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
                  ),
                ),
              ),
              if (isGlass) ...[
                const Gap(10),
                OneUiGlassSurface(
                  borderRadius: 28,
                  blurSigma: 14,
                  child: SizedBox(
                    width: 54,
                    height: 54,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onQuickAdd,
                        child: Icon(
                          Icons.add_rounded,
                          size: 26,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
