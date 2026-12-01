import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class FixBtn extends ConsumerWidget {
  const FixBtn({super.key, required this.height, required this.title, required this.icon, required this.onTap});

  final double height;
  final String title;
  final IconData icon;
  final GestureTapCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMobile = Breakpoint(context).isMobile();
    final color = theme.colorScheme.primary;
    final tileBg = isDark ? OneUiColors.darkCardHigh : const Color(0xFFF2F2F7);
    final borderRadius = BorderRadius.circular(22);

    return Expanded(
      child: Material(
        color: tileBg,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Container(
            alignment: Alignment.center,
            constraints: BoxConstraints(minHeight: height),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: isMobile ? 28 : 34, color: color),
                Gap(isMobile ? 6 : 8),
                Text(
                  title,
                  style: isMobile
                      ? theme.textTheme.labelMedium!.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        )
                      : theme.textTheme.labelLarge!.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
