import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';
import 'package:hiddify/core/widget/adaptive_icon.dart';
import 'package:hiddify/core/widget/one_ui_components.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top_widgets.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/proxy/preselect/preselect_proxy_provider.dart';
import 'package:hiddify/features/proxy/widget/proxy_tile.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class ProxiesOverviewPage extends HookConsumerWidget with PresLogger {
  const ProxiesOverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = ref.watch(translationsProvider).requireValue;

    final proxies = ref.watch(proxiesOverviewNotifierProvider);
    final preselect = ref.watch(preselectProxyProvider);
    final sortBy = ref.watch(proxiesSortNotifierProvider);
    final showResting = ref.watch(Preferences.showSleepingProxies);
    final isNarrowWindow = MediaQuery.sizeOf(context).width < 600;

    final actions = <Widget>[
      const KeepTopAction(),
      PopupMenuButton<ProxiesSort>(
        initialValue: sortBy,
        onSelected: ref.read(proxiesSortNotifierProvider.notifier).update,
        icon: const Icon(FluentIcons.arrow_sort_24_regular),
        tooltip: t.pages.proxies.sort,
        itemBuilder: (context) => [
          ...ProxiesSort.values.map((e) => PopupMenuItem(value: e, child: Text(e.present(t)))),
        ],
      ),
      PopupMenuButton<bool>(
        onSelected: (_) => ref.read(proxyPingStyleNotifierProvider.notifier).toggle(),
        icon: Icon(AdaptiveIcon(context).more),
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        itemBuilder: (context) => [
          PopupMenuItem(
            value: true,
            child: Row(
              children: [
                Checkbox(
                  value: ref.read(proxyPingStyleNotifierProvider) == ProxyPingStyle.signal,
                  onChanged: (_) => Navigator.pop(context, true),
                ),
                const Gap(8),
                Text(t.pages.proxies.signalStyle),
              ],
            ),
          ),
        ],
      ),
      const Gap(8),
    ];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButton: proxies.valueOrNull != null
          ? Padding(
              padding: EdgeInsets.only(bottom: isNarrowWindow ? kOneUiFloatingNavClearance - 8 : 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FloatingActionButton.small(
                    heroTag: 'upload-test',
                    onPressed: () async {
                      final group = proxies.valueOrNull;
                      if (group == null) return;
                      final count = group.items.where((e) => !e.isGroup && !e.resting).length;
                      if (await ref.read(dialogNotifierProvider.notifier).showSpeedTest(count: count)) {
                        await ref.read(proxiesOverviewNotifierProvider.notifier).speedTestAll();
                      }
                    },
                    tooltip: t.pages.proxies.speedTest.title,
                    child: const Icon(Icons.speed_rounded, size: 24),
                  ),
                  const Gap(10),
                  FloatingActionButton(
                    onPressed: () async => await ref.read(proxiesOverviewNotifierProvider.notifier).urlTest("select"),
                    tooltip: t.pages.proxies.testDelay,
                    child: const Icon(FluentIcons.flash_24_filled),
                  ),
                ],
              ),
            )
          : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final crossAxisCount = width >= 960
              ? 3
              : width >= 540
              ? 2
              : 1;

          return CustomScrollView(
            slivers: [
              OneUiSliverAppBar(
                title: t.pages.proxies.title,
                expandedHeight: 120,
                actions: actions,
              ),
              ...proxies.when(
                data: (group) {
                  if (group != null) {
                    final inUse = group.items.where((e) => !e.resting).toList();
                    final resting = group.items.where((e) => e.resting).toList();
                    final listed = inUse.where((e) => e.tag != lowestGroupTag && e.tag != balanceGroupTag).length;

                    Widget grid(List<OutboundInfo> items) => SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      sliver: SliverGrid.builder(
                        itemCount: items.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          mainAxisExtent: 74,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemBuilder: (context, index) {
                          final proxy = items[index];
                          return Material(
                            color: OneUiColors.cardColor(theme.brightness),
                            borderRadius: BorderRadius.circular(20),
                            clipBehavior: Clip.antiAlias,
                            child: ProxyTile(
                              proxy,
                              key: ValueKey(proxy.tag),
                              selected: group.selected == proxy.tag,
                              quiet: group.keepTopPicking,
                              onTap: () async {
                                await ref.read(preselectProxyProvider.notifier).selectServer(proxy.tag);
                                await ref.read(proxiesOverviewNotifierProvider.notifier).changeProxy(group.tag, proxy.tag);
                              },
                            ),
                          );
                        },
                      ),
                    );

                    final keepTop = SliverToBoxAdapter(
                      child: KeepTopFooter(listed: listed, picking: group.keepTopPicking, proxies: group.items),
                    );

                    return [
                      if (group.keepTopPicking) ...[
                        keepTop,
                        const SliverPadding(padding: EdgeInsets.only(top: 8)),
                        grid(inUse),
                      ] else ...[
                        grid(inUse),
                        keepTop,
                      ],
                      if (resting.isNotEmpty) ...[
                        SliverToBoxAdapter(
                          child: RestingProxiesHeader(
                            count: resting.length,
                            shown: showResting,
                            onToggle: () => ref.read(Preferences.showSleepingProxies.notifier).update(!showResting),
                          ),
                        ),
                        if (showResting) grid(resting),
                      ],
                      SliverPadding(
                        padding: EdgeInsets.only(bottom: isNarrowWindow ? 220 : 140),
                      ),
                    ];
                  }

                  if (!ref.watch(serviceRunningProvider) && preselect.servers.isNotEmpty) {
                    return [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                          child: Text(
                            'Выбор сервера до подключения',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      OneUiPreselectServersGrid(crossAxisCount: crossAxisCount),
                      SliverPadding(
                        padding: EdgeInsets.only(bottom: isNarrowWindow ? kOneUiFloatingNavClearance + 24 : 32),
                      ),
                    ];
                  }

                  return [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            ref.watch(serviceRunningProvider) ? t.pages.proxies.empty : t.pages.proxies.connectToSeeProxies,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ];
                },
                error: (error, stackTrace) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(t.pages.proxies.loadFailed, textAlign: TextAlign.center),
                            const Gap(12),
                            FilledButton(
                              onPressed: () => ref.invalidate(proxiesOverviewNotifierProvider),
                              child: Text(t.connection.tapToRetry),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                loading: () => const [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
