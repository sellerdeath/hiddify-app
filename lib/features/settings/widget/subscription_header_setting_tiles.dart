import 'package:flutter/material.dart';
import 'package:hiddify/core/http_client/subscription_headers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class SubscriptionHeaderSettingTiles extends ConsumerWidget {
  const SubscriptionHeaderSettingTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(subscriptionHeadersProvider);
    final notifier = ref.read(subscriptionHeadersProvider.notifier);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SwitchListTile.adaptive(
          title: const Text('Имитировать клиент Happ'),
          subtitle: Text(
            'HWID: ${config.hwid} · ${SubscriptionHeaderDefaults.deviceOs} ${config.deviceVerOs} (${SubscriptionHeaderDefaults.deviceModel})',
          ),
          secondary: const Icon(Icons.phonelink_setup_rounded),
          value: config.emulateHapp,
          onChanged: notifier.setEmulateHapp,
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
