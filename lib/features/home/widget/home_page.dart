import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/widget/one_ui_components.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/home/widget/connection_button.dart';
import 'package:hiddify/features/home/widget/local_proxy_hint.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/widget/profile_tile.dart';
import 'package:hiddify/features/proxy/active/active_proxy_card.dart';
import 'package:hiddify/features/proxy/active/active_proxy_delay_indicator.dart';
import 'package:hiddify/features/proxy/preselect/preselect_proxy_provider.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class HomePage extends HookConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = ref.watch(translationsProvider).requireValue;
    final activeProfile = ref.watch(activeProfileProvider);
    final hasAnyProfile = ref.watch(hasAnyProfileProvider).value ?? false;
    final isRunning = ref.watch(serviceRunningProvider);
    // Keep preselect provider active so it auto-applies selected server upon connect.
    ref.watch(preselectProxyProvider);

    final actions = <Widget>[
      if (hasAnyProfile)
        IconButton(
          tooltip: t.pages.home.quickSettings,
          icon: Icon(Icons.tune_rounded, color: theme.colorScheme.onSurface),
          onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showQuickSettings(),
        ),
      Semantics(
        key: const ValueKey("profile_add_button"),
        label: t.pages.profiles.add,
        child: IconButton(
          icon: Icon(Icons.add_rounded, color: theme.colorScheme.primary),
          onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
        ),
      ),
      const Gap(8),
    ];

    final titleRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Assets.images.logo.svg(height: 24),
        const Gap(8),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: t.common.appTitle),
              const TextSpan(text: " "),
              const WidgetSpan(child: AppVersionLabel(), alignment: PlaceholderAlignment.middle),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 600;

          if (isWide) {
            return SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
                    child: Row(
                      children: [
                        DefaultTextStyle(
                          style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
                          child: titleRow,
                        ),
                        const Spacer(),
                        ...actions,
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 16, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 11,
                            child: Column(
                              children: [
                                if (activeProfile case AsyncData(value: final profile?))
                                  ProfileTile(
                                    profile: profile,
                                    isMain: true,
                                    margin: const EdgeInsets.only(bottom: 12),
                                  ),
                                const Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      ConnectionButton(),
                                      ActiveProxyDelayIndicator(),
                                    ],
                                  ),
                                ),
                                const LocalProxyHint(),
                                const ActiveProxyFooter(),
                              ],
                            ),
                          ),
                          const Gap(14),
                          const Expanded(
                            flex: 10,
                            child: OneUiQuickServersPane(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
            child: CustomScrollView(
              physics: const ClampingScrollPhysics(),
              slivers: [
                OneUiSliverAppBar(
                  title: t.common.appTitle,
                  titleWidget: titleRow,
                  expandedHeight: 112,
                  actions: actions,
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: kOneUiFloatingNavClearance),
                    child: Column(
                      children: [
                        if (activeProfile case AsyncData(value: final profile?))
                          ProfileTile(
                            profile: profile,
                            isMain: true,
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          ),
                        const Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              ConnectionButton(),
                              ActiveProxyDelayIndicator(),
                              Gap(20),
                            ],
                          ),
                        ),
                        const LocalProxyHint(),
                        if (!isRunning && hasAnyProfile)
                          const OneUiPreselectServerCard()
                        else
                          const ActiveProxyFooter(),
                        const Gap(8),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class AppVersionLabel extends HookConsumerWidget {
  const AppVersionLabel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);

    final version = ref.watch(appInfoProvider).requireValue.presentVersion;
    if (version.isBlank) return const SizedBox();

    return Semantics(
      label: t.common.version,
      button: false,
      child: Container(
        decoration: BoxDecoration(color: theme.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          "$version · f${Constants.forkVersion}",
          textDirection: TextDirection.ltr,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSecondaryContainer),
        ),
      ),
    );
  }
}
