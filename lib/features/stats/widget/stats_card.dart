import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';
import 'package:hiddify/core/widget/spaced_list_widget.dart';

typedef PresentableStat = ({Widget label, Widget data, String? semanticLabel});

class StatsCard extends StatelessWidget {
  const StatsCard({
    super.key,
    this.title,
    this.titleStyle,
    this.padding = const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
    this.labelStyle,
    this.dataStyle,
    required this.stats,
  });

  final String? title;
  final TextStyle? titleStyle;
  final EdgeInsets padding;
  final TextStyle? labelStyle;
  final TextStyle? dataStyle;
  final List<PresentableStat> stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final effectiveTitleStyle = titleStyle ??
        theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        );
    final effectiveLabelStyle = labelStyle ??
        theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        );
    final effectiveDataStyle = dataStyle ??
        theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        );

    return Material(
      color: isDark ? OneUiColors.darkCardHigh : const Color(0xFFF2F2F7),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[Text(title!, style: effectiveTitleStyle), const Gap(8)],
            ...stats
                .map((stat) {
                  Widget label = IconTheme.merge(
                    data: IconThemeData(size: 15, color: theme.colorScheme.onSurfaceVariant),
                    child: DefaultTextStyle(
                      style: effectiveLabelStyle!,
                      overflow: TextOverflow.ellipsis,
                      child: stat.label,
                    ),
                  );
                  if (stat.semanticLabel != null) {
                    label = Tooltip(message: stat.semanticLabel, verticalOffset: 8, child: label);
                  }
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      label,
                      const Gap(8),
                      Flexible(
                        child: DefaultTextStyle(
                          style: effectiveDataStyle!,
                          overflow: TextOverflow.ellipsis,
                          child: stat.data,
                        ),
                      ),
                    ],
                  );
                })
                .toList()
                .spaceBy(height: 6),
          ],
        ),
      ),
    );
  }
}
