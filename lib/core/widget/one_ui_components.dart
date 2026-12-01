import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';

/// Bottom padding clearance so scrollable content clears the floating capsule nav bar.
const double kOneUiFloatingNavClearance = 96;

/// Ambient Liquid Glass backdrop:
/// - In Dark mode: pure OLED #000000 base with soft deep-space specular light orbs
///   so BackdropFilter glass panels visibly refract depth and light.
/// - In Light mode: crisp pearl canvas with subtle pastel sky/indigo refraction blooms.
/// - In One UI mode: clean solid OLED black / light gray canvas.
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

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: isDark ? Colors.black : OneUiColors.glassLightCanvas),
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _LiquidCausticsPainter(isDark: isDark),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _LiquidCausticsPainter extends CustomPainter {
  const _LiquidCausticsPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    void drawOrb(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0.0, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    final shortest = size.shortestSide;
    if (isDark) {
      // Pure OLED black stays true #000000 across most of the frame while subtle specular
      // blooms give Liquid Glass panels real light to refract through BackdropFilter.
      drawOrb(
        Offset(size.width * 0.14, size.height * 0.16),
        shortest * 0.58,
        const Color(0xFF0A84FF).withValues(alpha: 0.24),
      );
      drawOrb(
        Offset(size.width * 0.86, size.height * 0.24),
        shortest * 0.52,
        const Color(0xFF5E5CE6).withValues(alpha: 0.18),
      );
      drawOrb(
        Offset(size.width * 0.30, size.height * 0.88),
        shortest * 0.48,
        const Color(0xFF30D5C8).withValues(alpha: 0.14),
      );
    } else {
      drawOrb(
        Offset(size.width * 0.12, size.height * 0.14),
        shortest * 0.62,
        const Color(0xFF007AFF).withValues(alpha: 0.16),
      );
      drawOrb(
        Offset(size.width * 0.88, size.height * 0.22),
        shortest * 0.56,
        const Color(0xFF5856D6).withValues(alpha: 0.12),
      );
      drawOrb(
        Offset(size.width * 0.50, size.height * 0.90),
        shortest * 0.55,
        const Color(0xFF32ADE6).withValues(alpha: 0.13),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidCausticsPainter oldDelegate) => oldDelegate.isDark != isDark;
}

/// Paints Apple Liquid Glass directional specular rim lighting (bright top-left light edge,
/// soft bottom-right refraction rim) around a rounded rectangle.
class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({
    required this.borderRadius,
    required this.isDark,
    this.strokeWidth = 1.2,
  });

  final double borderRadius;
  final bool isDark;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(strokeWidth / 2), Radius.circular(borderRadius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.42),
                Colors.white.withValues(alpha: 0.08),
                const Color(0xFF64D2FF).withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.26),
              ]
            : [
                Colors.white.withValues(alpha: 0.96),
                Colors.white.withValues(alpha: 0.38),
                const Color(0xFF007AFF).withValues(alpha: 0.10),
                Colors.white.withValues(alpha: 0.85),
              ],
        stops: const [0.0, 0.35, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.isDark != isDark ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// True Apple Liquid Glass surface:
/// - Real BackdropFilter Gaussian blur (28 sigma)
/// - High-translucency glass tint + top specular lens sheen
/// - Directional specular rim lighting via CustomPainter
/// - Soft ambient shadow for floating depth
class OneUiGlassSurface extends StatelessWidget {
  const OneUiGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = OneUiRadii.pill,
    this.padding,
    this.blurSigma = 28,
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

    if (!isGlass) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1A1A20).withValues(alpha: 0.88)
                    : Colors.white.withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(borderRadius),
                border: Border.all(
                  color: isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.06),
                ),
              ),
              child: padding != null ? Padding(padding: padding!, child: child) : child,
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.55)
                : const Color(0xFF163366).withValues(alpha: 0.11),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: CustomPaint(
            foregroundPainter: _LiquidGlassRimPainter(
              borderRadius: borderRadius,
              isDark: isDark,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(borderRadius),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [
                          Colors.white.withValues(alpha: 0.16),
                          Colors.white.withValues(alpha: 0.06),
                          Colors.white.withValues(alpha: 0.09),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.78),
                          Colors.white.withValues(alpha: 0.48),
                          Colors.white.withValues(alpha: 0.62),
                        ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
              child: padding != null ? Padding(padding: padding!, child: child) : child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Grouped card container: solid One UI card in One UI mode, real BackdropFilter Liquid Glass card in Liquid Glass mode.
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
    final isGlass = context.isLiquidGlass;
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

    final Widget cardBody = isGlass
        ? OneUiGlassSurface(
            borderRadius: OneUiRadii.card,
            blurSigma: 24,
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
    this.expandedHeight = 124,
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
