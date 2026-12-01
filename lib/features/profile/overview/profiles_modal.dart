import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';
import 'package:hiddify/features/profile/notifier/profiles_update_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/profile/widget/profile_tile.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class ProfilesModal extends HookConsumerWidget {
  const ProfilesModal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final asyncProfiles = ref.watch(profilesNotifierProvider);

    ref.listen(profilesNotifierProvider, (_, next) {
      if (next.hasValue && next.value!.isEmpty) {
        if (context.canPop()) context.pop();
      }
    });

    final buttonStyle = FilledButton.styleFrom(
      backgroundColor: isDark ? OneUiColors.darkCardHigh : const Color(0xFFF2F2F7),
      foregroundColor: theme.colorScheme.onSurface,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: const StadiumBorder(),
    );

    final initialSize = PlatformUtils.isDesktop ? .60 : .38;
    return asyncProfiles.when(
      data: (data) => DraggableScrollableSheet(
        initialChildSize: initialSize,
        maxChildSize: 0.85,
        expand: false,
        builder: (context, scrollController) => ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: Stack(
            children: [
              ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 72),
                separatorBuilder: (context, index) => const Gap(10),
                controller: scrollController,
                itemBuilder: (context, index) => ProfileTile(key: ValueKey(data[index].id), profile: data[index]),
                itemCount: data.length,
              ),
              Positioned(
                bottom: 0,
                left: 14,
                right: 14,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        style: buttonStyle,
                        label: Text(t.common.sort, maxLines: 1, overflow: TextOverflow.ellipsis),
                        icon: Icon(Icons.sort_rounded, color: theme.colorScheme.primary, size: 20),
                        onPressed: () => ref.read(dialogNotifierProvider.notifier).showSortProfiles(),
                      ),
                      FilledButton.icon(
                        style: buttonStyle,
                        label: Text(
                          t.pages.profiles.updateSubscriptions,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        icon: Icon(Icons.sync_rounded, color: theme.colorScheme.primary, size: 20),
                        onPressed: () => ref.read(foregroundProfilesUpdateNotifierProvider.notifier).trigger(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      loading: () => const SizedBox(height: 160, child: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) => Padding(padding: const EdgeInsets.all(20), child: Text(t.presentShortError(error))),
    );
  }
}
