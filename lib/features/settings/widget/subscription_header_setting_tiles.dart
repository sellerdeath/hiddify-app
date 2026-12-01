import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/http_client/subscription_headers.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';
import 'package:hiddify/core/theme/ui_style_provider.dart';
import 'package:hiddify/core/widget/one_ui_components.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class SubscriptionHeaderSettingTiles extends ConsumerWidget {
  const SubscriptionHeaderSettingTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(subscriptionHeadersProvider);
    final notifier = ref.read(subscriptionHeadersProvider.notifier);
    final uiStyle = ref.watch(uiStyleProvider);
    final uiStyleNotifier = ref.read(uiStyleProvider.notifier);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          title: const Text('Стиль интерфейса'),
          subtitle: Text(uiStyle.label),
          leading: const Icon(Icons.palette_rounded),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _showUiStyleDialog(context, uiStyle, uiStyleNotifier),
        ),
        ListTile(
          title: const Text('Имитировать клиент Happ'),
          subtitle: Text(
            '${SubscriptionHeaderDefaults.deviceOs} ${config.deviceVerOs} (${SubscriptionHeaderDefaults.deviceModel})',
          ),
          leading: const Icon(Icons.phonelink_setup_rounded),
          trailing: context.isLiquidGlass
              ? LiquidGlassSwitch(value: config.emulateHapp, onChanged: notifier.setEmulateHapp)
              : Switch.adaptive(value: config.emulateHapp, onChanged: notifier.setEmulateHapp),
          onTap: () => notifier.setEmulateHapp(!config.emulateHapp),
        ),
        ListTile(
          title: const Text('HWID устройства'),
          subtitle: Text(
            config.hwid,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          leading: const Icon(Icons.fingerprint_rounded),
          trailing: IconButton(
            tooltip: 'Скопировать HWID',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: config.hwid));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('HWID скопирован в буфер обмена'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          onTap: () => _showHwidDialog(context, config.hwid, notifier),
        ),
        ListTile(
          title: const Text('User-Agent для подписок'),
          subtitle: Text(
            config.customUserAgent.isNotEmpty
                ? config.customUserAgent
                : config.emulateHapp
                ? 'По умолчанию (${SubscriptionHeaderDefaults.happUserAgent})'
                : 'Стандартный (Hiddify)',
          ),
          leading: const Icon(Icons.http_rounded),
          onTap: () => _showUserAgentDialog(context, config.customUserAgent, notifier),
        ),
      ],
    );
  }

  Future<void> _showUiStyleDialog(
    BuildContext context,
    AppUiStyle current,
    UiStyleNotifier notifier,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Стиль интерфейса'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final style in AppUiStyle.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  style == current ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  color: style == current ? Theme.of(ctx).colorScheme.primary : null,
                ),
                title: Text(style.label),
                subtitle: Text(style.subtitle),
                onTap: () async {
                  await notifier.setStyle(style);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  Future<void> _showHwidDialog(
    BuildContext context,
    String currentHwid,
    SubscriptionHeadersNotifier notifier,
  ) async {
    final controller = TextEditingController(text: currentHwid);
    String? errorText;

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            title: const Text('HWID устройства'),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: '10–64 символа: a-z, A-Z, 0-9, -, =',
                helperText: 'Формат: 10–64 символа [a-zA-Z0-9=-]',
                errorText: errorText,
              ),
              onChanged: (val) {
                final valid = SubscriptionHeaderDefaults.isValidHwid(val);
                setState(() {
                  errorText = valid ? null : 'Нужно 10–64 символа: латиница, цифры, - и =';
                });
              },
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await notifier.resetHwid();
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Сбросить'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Отмена'),
              ),
              TextButton(
                onPressed: () async {
                  final ok = await notifier.setCustomHwid(controller.text);
                  if (ok) {
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  } else {
                    setState(() {
                      errorText = 'Нужно 10–64 символа: латиница, цифры, - и =';
                    });
                  }
                },
                child: const Text('Сохранить'),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _showUserAgentDialog(
    BuildContext context,
    String currentValue,
    SubscriptionHeadersNotifier notifier,
  ) async {
    final controller = TextEditingController(text: currentValue);
    try {
      final result = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('User-Agent для подписок'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: SubscriptionHeaderDefaults.happUserAgent,
              helperText: 'Оставьте пустым для значения по умолчанию',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(''),
              child: const Text('Сбросить'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text),
              child: const Text('Сохранить'),
            ),
          ],
        ),
      );
      if (result != null) {
        await notifier.setCustomUserAgent(result);
      }
    } finally {
      controller.dispose();
    }
  }
}
