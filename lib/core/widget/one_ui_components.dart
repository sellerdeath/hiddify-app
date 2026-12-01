import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hiddify/core/theme/one_ui_theme.dart';
import 'package:hiddify/core/widget/liquid_glass_shader.dart';

/// Bottom padding clearance so scrollable content clears the floating capsule nav bar.
const double kOneUiFloatingNavClearance = 96;

/// Solid iOS / OLED backdrop: pure #F2F2F7 in Light mode, pure #000000 in Dark mode (no gradient blobs).
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: OneUiColors.canvasColor(Theme.of(context).brightness),
      child: child,
    );
  }
}

/// Paints subtle Apple Liquid Glass directional rim lighting on floating glass chrome.
class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({
    required this.borderRadius,
    required this.isDark,
    this.strokeWidth = 1.1,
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
                Colors.white.withValues(alpha: 0.38),
                Colors.white.withValues(alpha: 0.08),
                Colors.white.withValues(alpha: 0.22),
              ]
            : [
                Colors.white.withValues(alpha: 0.96),
                Colors.black.withValues(alpha: 0.08),
                Colors.white.withValues(alpha: 0.88),
              ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.isDark != isDark ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Crystal-clear Liquid Glass surface:
/// - On Android/Impeller: runs the custom GLSL fragment shader (edge lensing + RGB dispersion + soft blur).
/// - On Windows/Skia: falls back to crystal-clear low-opacity BackdropFilter blur (sigma 12) + specular rim.
class OneUiGlassSurface extends StatefulWidget {
  const OneUiGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = OneUiRadii.pill,
    this.padding,
    this.blurSigma = 12,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blurSigma;

  @override
  State<OneUiGlassSurface> createState() => _OneUiGlassSurfaceState();
}

class _OneUiGlassSurfaceState extends State<OneUiGlassSurface> {
  @override
  void initState() {
    super.initState();
    if (LiquidGlassShaderCache.isSupported && LiquidGlassShaderCache.program == null) {
      LiquidGlassShaderCache.ensureLoaded().then((program) {
        if (mounted && program != null) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isGlass = context.isLiquidGlass;

    final shaderFilter = isGlass
        ? LiquidGlassShaderCache.createFilter(radius: widget.borderRadius, isDark: isDark)
        : null;
    final usingShader = shaderFilter != null;

    final fillColor = usingShader
        ? Colors.transparent
        : isGlass
        ? (isDark
            ? const Color(0xFF1C1C1E).withValues(alpha: 0.42)
            : Colors.white.withValues(alpha: 0.38))
        : (isDark
            ? const Color(0xFF1C1C1E).withValues(alpha: 0.90)
            : Colors.white.withValues(alpha: 0.92));

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
            blurRadius: isGlass ? 22 : 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: BackdropFilter(
          filter: shaderFilter ?? ImageFilter.blur(sigmaX: widget.blurSigma, sigmaY: widget.blurSigma),
          child: CustomPaint(
            foregroundPainter: isGlass && !usingShader
                ? _LiquidGlassRimPainter(borderRadius: widget.borderRadius, isDark: isDark)
                : null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fillColor,
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: isGlass
                    ? null
                    : Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.06),
                      ),
              ),
              child: widget.padding != null ? Padding(padding: widget.padding!, child: widget.child) : widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive Apple Liquid Glass Switch: when pressed, the thumb expands into a transparent
/// refracting glass lens revealing the green/gray track underneath (like iOS 26 / macOS Tahoe).
class LiquidGlassSwitch extends StatefulWidget {
  const LiquidGlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  State<LiquidGlassSwitch> createState() => _LiquidGlassSwitchState();
}

class _LiquidGlassSwitchState extends State<LiquidGlassSwitch> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeTrack = isDark ? OneUiColors.darkGreen : OneUiColors.lightGreen;
    final inactiveTrack = isDark
        ? Colors.white.withValues(alpha: 0.22)
        : const Color(0xFF787880).withValues(alpha: 0.24);

    return GestureDetector(
      onTapDown: widget.onChanged == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onChanged == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onChanged == null ? null : () => widget.onChanged!(!widget.value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 54,
        height: 32,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: widget.value ? activeTrack : inactiveTrack,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          alignment: widget.value ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            width: _pressed ? 34 : 27,
            height: 27,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: _pressed ? Colors.white.withValues(alpha: 0.32) : Colors.white,
              border: _pressed
                  ? Border.all(color: Colors.white.withValues(alpha: 0.92), width: 1.5)
                  : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _pressed ? 0.24 : 0.16),
                  blurRadius: _pressed ? 10 : 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grouped content card on solid iOS/OLED canvas.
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
    final radius = isGlass ? 20.0 : OneUiRadii.card;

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
            color: OneUiColors.cardColor(theme.brightness),
            borderRadius: BorderRadius.circular(radius),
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

/// Collapsible SliverAppBar adapted for both One UI 9 and iOS/macOS Liquid Glass modes.
class OneUiSliverAppBar extends StatelessWidget {
  const OneUiSliverAppBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.expandedHeight = 120,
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
              letterSpacing: isGlass ? -0.4 : 0,
              color: theme.colorScheme.onSurface,
            ),
          ),
      actions: actions,
    );
  }
}
