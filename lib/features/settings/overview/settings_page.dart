import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';
import 'package:hiddify/core/widget/one_ui_components.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/notifier/config_option/config_option_notifier.dart';
import 'package:hiddify/features/settings/notifier/reset_tunnel/reset_tunnel_notifier.dart';
import 'package:hiddify/features/settings/overview/sections/chain_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/dns_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/general_page.dart';
import 'package:hiddify/features/settings/overview/sections/inbound_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/routing_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/tls_tricks_page.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

enum ConfigOptionSection {
  warp,
  fragment;

  static final _warpKey = GlobalKey(debugLabel: "warp-section-key");
  static final _fragmentKey = GlobalKey(debugLabel: "fragment-section-key");

  GlobalKey get key => switch (this) {
    ConfigOptionSection.warp => _warpKey,
    ConfigOptionSection.fragment => _fragmentKey,
  };
}

enum _SettingsPane { general, chain, routing, dns, inbound, tls }

class SettingsPage extends HookConsumerWidget {
  SettingsPage({super.key, String? section})
    : section = section != null ? ConfigOptionSection.values.byName(section) : null;

  final ConfigOptionSection? section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final hasAnyProfile = ref.watch(hasAnyProfileProvider).value ?? false;
    final selectedPane = useState<_SettingsPane>(
      section == ConfigOptionSection.fragment ? _SettingsPane.tls : _SettingsPane.general,
    );

    final menuButton = MenuAnchor(
      menuChildren: <Widget>[
        SubmenuButton(
          menuChildren: <Widget>[
            MenuItemButton(
              onPressed: () async => await ref
                  .read(dialogNotifierProvider.notifier)
                  .showConfirmation(
                    title: t.common.msg.import.confirm,
                    message: t.dialogs.confirmation.settings.import.msg,
                  )
                  .then((shouldImport) async {
                    if (shouldImport) {
                      await ref.read(configOptionNotifierProvider.notifier).importFromClipboard();
                    }
                  }),
              child: Text(t.pages.settings.options.import.clipboard),
            ),
            MenuItemButton(
              onPressed: () async => await ref
                  .read(dialogNotifierProvider.notifier)
                  .showConfirmation(
                    title: t.common.msg.import.confirm,
                    message: t.dialogs.confirmation.settings.import.msg,
                  )
                  .then((shouldImport) async {
                    if (shouldImport) {
                      await ref.read(configOptionNotifierProvider.notifier).importFromJsonFile();
                    }
                  }),
              child: Text(t.pages.settings.options.import.file),
            ),
          ],
          child: Text(t.common.import),
        ),
        SubmenuButton(
          menuChildren: <Widget>[
            MenuItemButton(
              onPressed: () async => await ref.read(configOptionNotifierProvider.notifier).exportJsonClipboard(),
              child: Text(t.pages.settings.options.export.anonymousToClipboard),
            ),
            MenuItemButton(
              onPressed: () async => await ref.read(configOptionNotifierProvider.notifier).exportJsonFile(),
              child: Text(t.pages.settings.options.export.anonymousToFile),
            ),
            const PopupMenuDivider(),
            MenuItemButton(
              onPressed: () async =>
                  await ref.read(configOptionNotifierProvider.notifier).exportJsonClipboard(excludePrivate: false),
              child: Text(t.pages.settings.options.export.allToClipboard),
            ),
            MenuItemButton(
              onPressed: () async =>
                  await ref.read(configOptionNotifierProvider.notifier).exportJsonFile(excludePrivate: false),
              child: Text(t.pages.settings.options.export.allToFile),
            ),
          ],
          child: Text(t.common.export),
        ),
        const PopupMenuDivider(),
        MenuItemButton(
          child: Text(t.pages.settings.options.reset),
          onPressed: () async => await ref.read(configOptionNotifierProvider.notifier).resetOption(),
        ),
      ],
      builder: (context, controller, child) => IconButton(
        onPressed: () {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        },
        icon: const Icon(Icons.more_vert_rounded),
      ),
    );

    Widget buildSectionTile({
      required String title,
      required IconData icon,
      required String namedLocation,
      required _SettingsPane pane,
      required bool isMasterDetail,
      Widget? subtitle,
    }) {
      final isSelected = isMasterDetail && selectedPane.value == pane;
      return SettingsSection(
        title: title,
        icon: icon,
        subtitle: subtitle,
        namedLocation: namedLocation,
        selected: isSelected,
        showChevron: !isMasterDetail,
        onTapOverride: isMasterDetail ? () => selectedPane.value = pane : null,
      );
    }

    List<Widget> buildGroupedSections({required bool isMasterDetail}) {
      final isMobile = Breakpoint(context).isMobile();
      return [
        OneUiSectionCard(
          children: [
            buildSectionTile(
              title: t.pages.settings.general.title,
              icon: Icons.layers_rounded,
              namedLocation: context.namedLocation('general'),
              pane: _SettingsPane.general,
              isMasterDetail: isMasterDetail,
            ),
            if (hasAnyProfile)
              buildSectionTile(
                title: t.pages.settings.chain.title,
                icon: Icons.webhook_rounded,
                subtitle: Text(t.pages.settings.chain.subtitle),
                namedLocation: context.namedLocation('chainOptions'),
                pane: _SettingsPane.chain,
                isMasterDetail: isMasterDetail,
              ),
          ],
        ),
        OneUiSectionCard(
          children: [
            buildSectionTile(
              title: t.pages.settings.routing.title,
              icon: Icons.route_rounded,
              namedLocation: context.namedLocation('routingOptions'),
              pane: _SettingsPane.routing,
              isMasterDetail: isMasterDetail,
            ),
            buildSectionTile(
              title: t.pages.settings.dns.title,
              icon: Icons.dns_rounded,
              namedLocation: context.namedLocation('dnsOptions'),
              pane: _SettingsPane.dns,
              isMasterDetail: isMasterDetail,
            ),
            buildSectionTile(
              title: t.pages.settings.inbound.title,
              icon: Icons.input_rounded,
              namedLocation: context.namedLocation('inboundOptions'),
              pane: _SettingsPane.inbound,
              isMasterDetail: isMasterDetail,
            ),
            buildSectionTile(
              title: t.pages.settings.tlsTricks.title,
              icon: Icons.content_cut_rounded,
              namedLocation: context.namedLocation('tlsTricks'),
              pane: _SettingsPane.tls,
              isMasterDetail: isMasterDetail,
            ),
          ],
        ),
        if ((PlatformUtils.isIOS || PlatformUtils.isMacOS) &&
            ref.watch(hiddifyCoreServiceProvider).core.hasVpnProfile)
          OneUiSectionCard(
            children: [
              ListTile(
                title: Text(t.pages.settings.resetTunnel),
                leading: const Icon(Icons.autorenew_rounded),
                onTap: () async {
                  await ref.read(resetTunnelNotifierProvider.notifier).run();
                },
              ),
            ],
          ),
        if (isMobile)
          OneUiSectionCard(
            children: [
              SettingsSection(
                title: t.pages.logs.title,
                icon: Icons.description_rounded,
                namedLocation: context.namedLocation('logs'),
              ),
              SettingsSection(
                title: t.pages.about.title,
                icon: Icons.info_rounded,
                namedLocation: context.namedLocation('about'),
              ),
            ],
          ),
      ];
    }

    Widget buildDetailPane(_SettingsPane pane) {
      return switch (pane) {
        _SettingsPane.general => const GeneralPage(embedded: true),
        _SettingsPane.chain => hasAnyProfile ? const ChainOptionsPage() : const GeneralPage(embedded: true),
        _SettingsPane.routing => const RoutingOptionsPage(routeRule: null),
        _SettingsPane.dns => const DnsOptionsPage(),
        _SettingsPane.inbound => const InboundOptionsPage(),
        _SettingsPane.tls => const TlsTricksPage(),
      };
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 600;

          if (isWide) {
            return SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: constraints.maxWidth >= 900 ? 320 : 268,
                    child: CustomScrollView(
                      slivers: [
                        OneUiSliverAppBar(
                          title: t.pages.settings.title,
                          expandedHeight: 112,
                          actions: [menuButton, const Gap(4)],
                        ),
                        SliverList(
                          delegate: SliverChildListDelegate([
                            ...buildGroupedSections(isMasterDetail: true),
                            const Gap(20),
                          ]),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 10, 14, 10),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(OneUiRadii.card),
                        child: buildDetailPane(selectedPane.value),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              OneUiSliverAppBar(
                title: t.pages.settings.title,
                expandedHeight: 120,
                actions: [menuButton, const Gap(8)],
              ),
              SliverList(
                delegate: SliverChildListDelegate([
                  ...buildGroupedSections(isMasterDetail: false),
                  const Gap(kOneUiFloatingNavClearance + 16),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}

class SettingsSection extends HookConsumerWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    required this.namedLocation,
    this.selected = false,
    this.showChevron = true,
    this.onTapOverride,
  });

  final String title;
  final Widget? subtitle;
  final IconData icon;
  final String namedLocation;
  final bool selected;
  final bool showChevron;
  final VoidCallback? onTapOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListTile(
      selected: selected,
      selectedTileColor: theme.colorScheme.primary.withValues(alpha: isDark ? 0.22 : 0.12),
      selectedColor: theme.colorScheme.primary,
      leading: Icon(icon),
      title: Text(
        title,
        style: selected ? const TextStyle(fontWeight: FontWeight.w700) : null,
      ),
      subtitle: subtitle,
      trailing: showChevron ? const Icon(Icons.chevron_right_rounded) : null,
      onTap: onTapOverride ?? () => context.go(namedLocation),
    );
  }
}
