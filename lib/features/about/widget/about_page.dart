import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/widget/adaptive_icon.dart';
import 'package:hiddify/core/widget/one_ui_components.dart';
import 'package:hiddify/features/app_update/notifier/app_update_notifier.dart';
import 'package:hiddify/features/app_update/notifier/app_update_state.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class AboutPage extends HookConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final appInfo = ref.watch(appInfoProvider).requireValue;
    final appUpdate = ref.watch(appUpdateNotifierProvider);
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    ref.listen(appUpdateNotifierProvider, (_, next) async {
      if (!context.mounted) return;
      switch (next) {
        case AppUpdateStateAvailable(:final versionInfo) || AppUpdateStateIgnored(:final versionInfo):
          return await ref
              .read(dialogNotifierProvider.notifier)
              .showNewVersion(currentVersion: appInfo.presentVersion, newVersion: versionInfo, canIgnore: false);
        case AppUpdateStateError(:final error):
          return ref.read(inAppNotificationControllerProvider).showErrorToast(t.presentShortError(error));
        case AppUpdateStateNotAvailable():
          return ref.read(inAppNotificationControllerProvider).showSuccessToast(t.pages.about.notAvailableMsg);
      }
    });

    final updateAndToolsTiles = <Widget>[
      if (appInfo.release.allowCustomUpdateChecker)
        ListTile(
          title: Text(t.pages.about.checkForUpdate),
          trailing: switch (appUpdate) {
            AppUpdateStateChecking() => const SizedBox(width: 24, height: 24, child: CircularProgressIndicator()),
            _ => const Icon(FluentIcons.arrow_sync_24_regular),
          },
          onTap: () async {
            await ref.read(appUpdateNotifierProvider.notifier).check();
          },
        ),
      if (PlatformUtils.isDesktop)
        ListTile(
          title: Text(t.pages.about.openWorkingDir),
          trailing: const Icon(FluentIcons.open_folder_24_regular),
          onTap: () async {
            final path = ref.watch(appDirectoriesProvider).requireValue.workingDir.uri;
            await UriUtils.tryLaunch(path);
          },
        ),
    ];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          OneUiSliverAppBar(
            title: t.pages.about.title,
            expandedHeight: 120,
            actions: [
              PopupMenuButton(
                icon: Icon(AdaptiveIcon(context).more),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: Text(t.common.addToClipboard),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: appInfo.format()));
                    },
                  ),
                ],
              ),
              const Gap(8),
            ],
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              OneUiSectionCard(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                showDividers: false,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Assets.images.logo.svg(width: 60, height: 60),
                      const Gap(16),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.common.appTitle,
                              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const Gap(4),
                            Text("${t.common.version} ${appInfo.presentVersion}"),
                            const Gap(4),
                            Text(
                              "Fork v${Constants.forkVersion} · sellerdeath (Happ + HWID)",
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (updateAndToolsTiles.isNotEmpty) OneUiSectionCard(children: updateAndToolsTiles),
              OneUiSectionCard(
                children: [
                  ListTile(
                    title: Text(t.pages.about.reportProblem),
                    subtitle: Text(t.pages.about.reportProblemMsg),
                    trailing: const Icon(FluentIcons.chat_warning_24_regular),
                    onTap: () async {
                      await ref.read(dialogNotifierProvider.notifier).showReportProblem();
                    },
                  ),
                  ListTile(
                    title: Text(t.pages.about.sourceCode),
                    trailing: const Icon(FluentIcons.open_24_regular),
                    onTap: () async {
                      await UriUtils.tryLaunch(Uri.parse(Constants.githubUrl));
                    },
                  ),
                  ListTile(
                    title: Text(t.pages.about.termsAndConditions),
                    trailing: const Icon(FluentIcons.open_24_regular),
                    onTap: () async {
                      await UriUtils.tryLaunch(Uri.parse(Constants.termsAndConditionsUrl));
                    },
                  ),
                  ListTile(
                    title: Text(t.pages.about.privacyPolicy),
                    trailing: const Icon(FluentIcons.open_24_regular),
                    onTap: () async {
                      await UriUtils.tryLaunch(Uri.parse(Constants.privacyPolicyUrl));
                    },
                  ),
                ],
              ),
              Gap(isNarrow ? kOneUiFloatingNavClearance + 16 : 24),
            ]),
          ),
        ],
      ),
    );
  }
}
