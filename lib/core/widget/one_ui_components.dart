import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';

/// Bottom padding clearance so scrollable content clears the floating capsule nav bar.
const double kOneUiFloatingNavClearance = 96;

/// Renders an ambient frosted backdrop in Liquid Glass mode, or a clean solid canvas in One UI mode.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    if (!context.isLiquidGlass) {
      return ColoredBox(color: theme.canvasColor, child: child);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF081122), Color(0xFF060912), Color(0xFF0C1222)]
              : const [Color(0xFFE3EEFF), Color(0xFFF3F6FC), Color(0xFFE9E7FA)],
          stops: const [0.0, 0.52, 1.0],
        ),
      ),
      child: child,
    );
  }
}

/// Frosted glass surface used for floating capsules, sheets, and Liquid Glass panels.
class OneUiGlassSurface extends StatelessWidget {
  const OneUiGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = OneUiRadii.pill,
    this.padding,
    this.blurSigma = 26,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isGlass = context.isLiquidGlass;
    final topHighlight = isGlass
        ? (isDark ? Colors.white.withValues(alpha: 0.13) : Colors.white.withValues(alpha: 0.86))
        : (isDark ? const Color(0xFF1E1E24).withValues(alpha: 0.84) : Colors.white.withValues(alpha: 0.88));
    final bottomFill = isGlass
        ? (isDark ? const Color(0xFF141B2B).withValues(alpha: 0.66) : Colors.white.withValues(alpha: 0.54))
        : (isDark ? const Color(0xFF1E1E24).withValues(alpha: 0.84) : Colors.white.withValues(alpha: 0.88));
    final border = isGlass
        ? OneUiColors.glassBorderColor(theme.brightness)
        : (isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.06));

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: isGlass ? 0.45 : 0.34)
                : const Color(0xFF1F3A68).withValues(alpha: isGlass ? 0.10 : 0.07),
            blurRadius: isGlass ? 24 : 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [topHighlight, bottomFill],
              ),
              border: Border.all(color: border),
            ),
            child: padding != null ? Padding(padding: padding!, child: child) : child,
          ),
        ),
      ),
    );
  }
}

/// Grouped card container: solid One UI card in One UI mode, translucent Liquid Glass card in Liquid Glass mode.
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
    final isDark = theme.brightness == Brightness.dark;
    final isGlass = context.isLiquidGlass;
    final dividerColor = OneUiColors.dividerColor(theme.brightness);
    final border = OneUiColors.glassBorderColor(theme.brightness);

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

    final Widget cardBody = isGlass
        ? DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(OneUiRadii.card),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        Colors.white.withValues(alpha: 0.09),
                        const Color(0xFF151C2C).withValues(alpha: 0.72),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.88),
                        Colors.white.withValues(alpha: 0.62),
                      ],
              ),
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.28)
                      : const Color(0xFF1F3A68).withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(OneUiRadii.card),
              child: Material(
                color: Colors.transparent,
                child: Padding(
                  padding: padding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: spacedChildren,
                  ),
                ),
              ),
            ),
          )
        : Material(
            color: OneUiColors.cardColor(theme.brightness),
            borderRadius: BorderRadius.circular(OneUiRadii.card),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: padding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: spacedChildren,
              ),
            ),
          );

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
          cardBody,
        ],
      ),
    );
  }
}

/// Collapsible SliverAppBar adapted for both One UI 9 and Liquid Glass modes.
class OneUiSliverAppBar extends StatelessWidget {
  const OneUiSliverAppBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.expandedHeight = 128,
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
    final isGlass = context.isLiquidGlass;

    return SliverAppBar.large(
      pinned: pinned,
      stretch: true,
      expandedHeight: expandedHeight,
      backgroundColor: isGlass ? Colors.transparent : theme.scaffoldBackgroundColor,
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
              letterSpacing: isGlass ? -0.4 : 0,
              color: theme.colorScheme.onSurface,
            ),
          ),
      actions: actions,
    );
  }
}
