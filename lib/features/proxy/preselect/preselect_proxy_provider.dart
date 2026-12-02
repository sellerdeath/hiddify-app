import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';
import 'package:hiddify/core/widget/one_ui_components.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _keySelectedPrefix = 'fork_preselect_proxy_';
const _keyCachedListPrefix = 'fork_cached_proxies_';

final _coreIndexSuffix = RegExp(r'\s*§\s*\d+$');

/// Strips internal hiddify-core index suffixes like ` § 56` for clean display.
String displayProxyTag(String tag) => tag.replaceFirst(_coreIndexSuffix, '').trim();

const _ignoredOutboundTags = {
  'direct',
  'block',
  'dns',
  'dns-out',
  'bypass',
  'select',
  'auto',
  'lowest',
  'balance',
  'urltest',
  'selector',
};

const _ignoredProtocols = {
  'direct',
  'block',
  'dns',
  'freedom',
  'blackhole',
  'loopback',
  'selector',
  'urltest',
};

class PreselectProxyState {
  const PreselectProxyState({
    this.profileId,
    this.servers = const [],
    this.selectedTag,
  });

  final String? profileId;
  final List<String> servers;
  final String? selectedTag;

  String? get effectiveSelectedTag {
    if (selectedTag != null && servers.contains(selectedTag)) return selectedTag;
    return servers.isNotEmpty ? servers.first : null;
  }
}

class PreselectProxyNotifier extends StateNotifier<PreselectProxyState> {
  PreselectProxyNotifier(this._ref, this._prefs) : super(const PreselectProxyState());

  final Ref _ref;
  final SharedPreferences _prefs;
  String? _appliedProfileId;

  Future<void> loadForProfile(String? profileId) async {
    if (profileId != state.profileId) {
      _appliedProfileId = null;
    }
    if (profileId == null || profileId.isEmpty) {
      state = const PreselectProxyState();
      return;
    }

    final savedSelected = _prefs.getString('$_keySelectedPrefix$profileId');
    final cachedList = _prefs.getStringList('$_keyCachedListPrefix$profileId') ?? const <String>[];

    final parsedFromFile = await _extractServerTagsFromFile(profileId);
    final merged = cachedList.isNotEmpty ? cachedList : parsedFromFile;

    if (!mounted) return;
    state = PreselectProxyState(
      profileId: profileId,
      servers: merged,
      selectedTag: savedSelected,
    );

    // If VPN is already running on the newly switched profile, apply its saved server immediately.
    final liveGroup = _ref.read(proxiesOverviewNotifierProvider).valueOrNull;
    if (liveGroup != null) {
      await syncWithLiveGroup(liveGroup);
    }
  }

  Future<void> selectServer(String tag) async {
    final profileId = state.profileId;
    if (profileId == null) return;
    await _prefs.setString('$_keySelectedPrefix$profileId', tag);
    state = PreselectProxyState(
      profileId: profileId,
      servers: state.servers,
      selectedTag: tag,
    );
  }

  /// Caches live server tags from hiddify-core and applies the user's preselected server
  /// once per connection AND whenever the user switches to another profile while connected.
  Future<void> syncWithLiveGroup(OutboundGroup? group) async {
    if (group == null) {
      _appliedProfileId = null;
      return;
    }

    final profileId = state.profileId;
    if (profileId == null || profileId.isEmpty) return;

    final desired = state.selectedTag;
    if (_appliedProfileId != profileId) {
      if (desired != null && desired.isNotEmpty) {
        final match = _findMatchingTag(group, desired);
        if (match == null) {
          // Live group still belongs to the previous profile while core is restarting; wait for next emit.
          return;
        }
        _appliedProfileId = profileId;
        if (match != group.selected) {
          await _ref.read(proxiesOverviewNotifierProvider.notifier).changeProxy(group.tag, match);
        }
      } else {
        _appliedProfileId = profileId;
      }
    }

    final liveTags = group.items
        .where((e) => !e.isGroup && e.tag != lowestGroupTag && e.tag != balanceGroupTag)
        .map((e) => e.tag)
        .where((tag) => tag.isNotEmpty)
        .toList();

    if (liveTags.isNotEmpty) {
      await _prefs.setStringList('$_keyCachedListPrefix$profileId', liveTags);
      if (mounted && state.profileId == profileId) {
        state = PreselectProxyState(
          profileId: profileId,
          servers: liveTags,
          selectedTag: state.selectedTag ?? group.selected,
        );
      }
    }
  }

  static String? _findMatchingTag(OutboundGroup group, String desired) {
    for (final item in group.items) {
      if (item.tag == desired) return item.tag;
    }
    final cleanDesired = displayProxyTag(desired);
    for (final item in group.items) {
      if (displayProxyTag(item.tag) == cleanDesired) return item.tag;
    }
    return null;
  }

  Future<List<String>> _extractServerTagsFromFile(String profileId) async {
    try {
      final resolver = _ref.read(profilePathResolverProvider);
      final file = resolver.file(profileId);
      if (!file.existsSync()) return const [];
      final raw = (await file.readAsString()).trim();
      if (raw.isEmpty) return const [];

      if (raw.startsWith('{') || raw.startsWith('[')) {
        return _extractFromJson(raw);
      }
      return _extractFromUriLines(raw);
    } catch (_) {
      return const [];
    }
  }

  static List<String> _extractFromJson(String raw) {
    final result = <String>[];
    final seen = <String>{};
    try {
      final decoded = jsonDecode(raw);
      final objects = switch (decoded) {
        final List<dynamic> list => list.whereType<Map<String, dynamic>>().toList(),
        final Map<String, dynamic> map => [map],
        _ => <Map<String, dynamic>>[],
      };

      for (final obj in objects) {
        final outbounds = obj['outbounds'];
        if (outbounds is List) {
          for (final item in outbounds) {
            if (item is! Map<String, dynamic>) continue;
            final tag = item['tag']?.toString().trim() ?? '';
            final type = (item['type'] ?? item['protocol'])?.toString().trim().toLowerCase() ?? '';
            if (tag.isEmpty) continue;
            if (_ignoredOutboundTags.contains(tag.toLowerCase())) continue;
            if (_ignoredProtocols.contains(type)) continue;
            if (seen.add(tag)) result.add(tag);
          }
        }
      }
    } catch (_) {
      // Ignore malformed json.
    }
    return result;
  }

  static List<String> _extractFromUriLines(String raw) {
    final result = <String>[];
    final seen = <String>{};
    for (final line in raw.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#') || trimmed.startsWith('//')) continue;
      final uri = Uri.tryParse(trimmed);
      if (uri == null || !uri.hasFragment) continue;
      final name = Uri.decodeComponent(uri.fragment).trim();
      if (name.isNotEmpty && seen.add(name)) {
        result.add(name);
      }
    }
    return result;
  }
}

final preselectProxyProvider = StateNotifierProvider<PreselectProxyNotifier, PreselectProxyState>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider).requireValue;
  final notifier = PreselectProxyNotifier(ref, prefs);

  ref.listen(activeProfileProvider, (_, next) {
    notifier.loadForProfile(next.valueOrNull?.id);
  }, fireImmediately: true);

  ref.listen(proxiesOverviewNotifierProvider, (_, next) {
    notifier.syncWithLiveGroup(next.valueOrNull);
  }, fireImmediately: true);

  return notifier;
});

/// Compact One UI card shown on the narrow outer screen when disconnected,
/// allowing the user to pick the target server before connecting.
class OneUiPreselectServerCard extends ConsumerWidget {
  const OneUiPreselectServerCard({super.key, this.margin = const EdgeInsets.symmetric(horizontal: 16)});

  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preselect = ref.watch(preselectProxyProvider);
    if (preselect.servers.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final selected = displayProxyTag(preselect.effectiveSelectedTag ?? preselect.servers.first);

    return Padding(
      padding: margin,
      child: Material(
        color: OneUiColors.cardColor(theme.brightness),
        borderRadius: BorderRadius.circular(OneUiRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openServerSheet(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.dns_rounded, color: theme.colorScheme.primary, size: 22),
                ),
                const Gap(14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Сервер для подключения',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Gap(2),
                      Text(
                        selected,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const Gap(8),
                Icon(Icons.unfold_more_rounded, color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openServerSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Material(
            color: OneUiColors.cardColor(Theme.of(ctx).brightness),
            borderRadius: BorderRadius.circular(OneUiRadii.sheet),
            clipBehavior: Clip.antiAlias,
            elevation: 8,
            child: DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              expand: false,
              builder: (_, scrollController) => Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _PreselectServerListBody(
                  scrollController: scrollController,
                  onPicked: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Adaptive grid of preselectable servers for ProxiesOverviewPage when disconnected.
class OneUiPreselectServersGrid extends ConsumerWidget {
  const OneUiPreselectServersGrid({super.key, required this.crossAxisCount});

  final int crossAxisCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(preselectProxyProvider);
    final selected = state.effectiveSelectedTag;
    final isDark = theme.brightness == Brightness.dark;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      sliver: SliverGrid.builder(
        itemCount: state.servers.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisExtent: 68,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemBuilder: (context, index) {
          final tag = state.servers[index];
          final isSelected = tag == selected;
          return Material(
            color: isSelected
                ? theme.colorScheme.primary.withValues(alpha: isDark ? 0.24 : 0.14)
                : OneUiColors.cardColor(theme.brightness),
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => ref.read(preselectProxyProvider.notifier).selectServer(tag),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                    const Gap(12),
                    Expanded(
                      child: Text(
                        displayProxyTag(tag),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Right-hand panel for the unfolded foldable Home screen (>= 600 dp):
/// displays servers both BEFORE connecting (preselect) and AFTER connecting (live ping + 1-tap switch).
class OneUiQuickServersPane extends ConsumerWidget {
  const OneUiQuickServersPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final liveGroup = ref.watch(proxiesOverviewNotifierProvider).valueOrNull;
    final preselect = ref.watch(preselectProxyProvider);

    final inner = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Серверы',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Gap(2),
                      Text(
                        liveGroup != null
                            ? 'Нажмите для мгновенного переключения'
                            : 'Выбор сервера до подключения',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (liveGroup != null)
                  IconButton(
                    tooltip: 'Проверить пинг',
                    icon: Icon(Icons.bolt_rounded, color: theme.colorScheme.primary),
                    onPressed: () => ref.read(proxiesOverviewNotifierProvider.notifier).urlTest('select'),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: OneUiColors.dividerColor(theme.brightness)),
          Expanded(
            child: liveGroup != null
                ? _LiveQuickList(group: liveGroup)
                : preselect.servers.isNotEmpty
                ? const _PreselectServerListBody()
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Обновите подписку или подключитесь, чтобы увидеть список серверов',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      );

    if (context.isLiquidGlass) {
      return OneUiGlassSurface(
        borderRadius: OneUiRadii.card,
        blurSigma: 26,
        child: Material(color: Colors.transparent, child: inner),
      );
    }

    return Material(
      color: OneUiColors.cardColor(theme.brightness),
      borderRadius: BorderRadius.circular(OneUiRadii.card),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }
}

class _LiveQuickList extends ConsumerWidget {
  const _LiveQuickList({required this.group});

  final OutboundGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final items = group.items.where((e) => !e.resting).toList();

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Gap(4),
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = group.selected == item.tag;
        final delay = item.urlTestDelay;
        final hasDelay = delay > 0 && delay < 65000;

        return Material(
          color: isSelected
              ? theme.colorScheme.primary.withValues(alpha: theme.brightness == Brightness.dark ? 0.22 : 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(OneUiRadii.tile),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            dense: true,
            title: Text(
              displayProxyTag(item.tag),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface,
              ),
            ),
            subtitle: Text(
              item.type,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            trailing: hasDelay
                ? Text(
                    '$delay ms',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: delay < 200
                          ? Colors.green
                          : delay < 500
                          ? Colors.orange
                          : theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : isSelected
                ? Icon(Icons.check_circle_rounded, size: 18, color: theme.colorScheme.primary)
                : null,
            onTap: () async {
              await ref.read(preselectProxyProvider.notifier).selectServer(item.tag);
              await ref.read(proxiesOverviewNotifierProvider.notifier).changeProxy(group.tag, item.tag);
            },
          ),
        );
      },
    );
  }
}

class _PreselectServerListBody extends ConsumerWidget {
  const _PreselectServerListBody({this.scrollController, this.onPicked});

  final ScrollController? scrollController;
  final VoidCallback? onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(preselectProxyProvider);
    final selected = state.effectiveSelectedTag;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onPicked != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Text(
              'Выберите сервер до подключения',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        Expanded(
          child: ListView.separated(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 20),
            itemCount: state.servers.length,
            separatorBuilder: (_, _) => const Gap(4),
            itemBuilder: (context, index) {
              final tag = state.servers[index];
              final isSelected = tag == selected;
              return Material(
                color: isSelected
                    ? theme.colorScheme.primary.withValues(alpha: theme.brightness == Brightness.dark ? 0.22 : 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(OneUiRadii.tile),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                    color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
                  title: Text(
                    displayProxyTag(tag),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                    ),
                  ),
                  onTap: () async {
                    await ref.read(preselectProxyProvider.notifier).selectServer(tag);
                    onPicked?.call();
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
