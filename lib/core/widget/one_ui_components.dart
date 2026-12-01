import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';

/// Bottom padding clearance so scrollable content clears the floating pill navigation bar.
const double kOneUiFloatingNavClearance = 96;

/// Frosted glass container with BackdropFilter blur and subtle border in One UI 9 / 9.5 style.
class OneUiGlassSurface extends StatelessWidget {
  const OneUiGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = OneUiRadii.pill,
    this.padding,
    this.blurSigma = 22,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tint = isDark
        ? const Color(0xFF1E1E24).withValues(alpha: 0.78)
        : Colors.white.withValues(alpha: 0.82);
    final border = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.08);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: padding != null ? Padding(padding: padding!, child: child) : child,
        ),
      ),
    );
  }
}

/// Grouped One UI card container with rounded corners (24 dp) and optional hairline dividers.
class OneUiSectionCard extends StatelessWidget {
  const OneUiSectionCard({
    super.key,
    required this.children,
    this.title,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    this.padding = const EdgeInsets.symmetric(vertical: 4),
    this.showDividers = true,
  });

  final List<Widget> children;
  final String? title;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final bool showDividers;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final cardBg = OneUiColors.cardColor(theme.brightness);
    final dividerColor = OneUiColors.dividerColor(theme.brightness);

    final spacedChildren = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      spacedChildren.add(children[i]);
      if (showDividers && i < children.length - 1) {
        spacedChildren.add(
          Divider(
            height: 1,
            thickness: 1,
            indent: 18,
            endIndent: 18,
            color: dividerColor,
          ),
        );
      }
    }

    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null && title!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8, top: 4),
              child: Text(
                title!,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Material(
            color: cardBg,
            borderRadius: BorderRadius.circular(OneUiRadii.card),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: padding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: spacedChildren,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ergonomic collapsible One UI SliverAppBar with a large expanded header for one-handed reach.
class OneUiSliverAppBar extends StatelessWidget {
  const OneUiSliverAppBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.expandedHeight = 136,
    this.pinned = true,
  });

  final String title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget? leading;
  final double expandedHeight;
  final bool pinned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SliverAppBar.large(
      pinned: pinned,
      stretch: true,
      expandedHeight: expandedHeight,
      backgroundColor: theme.scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      leading: leading,
      title: titleWidget ??
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
      actions: actions,
    );
  }
}
