import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/theme/ui_style_provider.dart';

class AppUiStyleExtension extends ThemeExtension<AppUiStyleExtension> {
  const AppUiStyleExtension(this.style);

  final AppUiStyle style;

  @override
  AppUiStyleExtension copyWith({AppUiStyle? style}) => AppUiStyleExtension(style ?? this.style);

  @override
  AppUiStyleExtension lerp(ThemeExtension<AppUiStyleExtension>? other, double t) {
    if (other is! AppUiStyleExtension) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppUiStyleBuildContext on BuildContext {
  AppUiStyle get uiStyle => Theme.of(this).extension<AppUiStyleExtension>()?.style ?? AppUiStyle.liquidGlass;
  bool get isLiquidGlass => uiStyle == AppUiStyle.liquidGlass;
}

abstract final class OneUiRadii {
  static const double card = 24;
  static const double dialog = 26;
  static const double sheet = 28;
  static const double pill = 34;
  static const double tile = 18;
}

abstract final class OneUiColors {
  // Apple iOS / macOS fixed Light & OLED Dark palettes (no Material You dynamic color)
  static const Color lightAccent = Color(0xFF007AFF);
  static const Color darkAccent = Color(0xFF0A84FF);
  static const Color lightGreen = Color(0xFF34C759);
  static const Color darkGreen = Color(0xFF30D158);

  // Solid iOS / One UI grouped backgrounds — pure white/gray in Light, pure OLED #000000 in Dark
  static const Color lightCanvas = Color(0xFFF2F2F7);
  static const Color lightCard = Colors.white;
  static const Color darkCanvas = Colors.black;
  static const Color darkCard = Color(0xFF1C1C1E);
  static const Color darkCardHigh = Color(0xFF2C2C2E);

  static final ColorScheme liquidLightScheme = ColorScheme.fromSeed(
    seedColor: lightAccent,
    primary: lightAccent,
    onPrimary: Colors.white,
    secondary: const Color(0xFF5856D6),
    surface: lightCanvas,
    onSurface: const Color(0xFF000000),
    onSurfaceVariant: const Color(0xFF6C6C70),
    error: const Color(0xFFFF3B30),
  );

  static final ColorScheme liquidDarkScheme = ColorScheme.fromSeed(
    seedColor: darkAccent,
    brightness: Brightness.dark,
    primary: darkAccent,
    onPrimary: Colors.white,
    secondary: const Color(0xFF5E5CE6),
    surface: darkCanvas,
    onSurface: const Color(0xFFFFFFFF),
    onSurfaceVariant: const Color(0xFF8E8E93),
    error: const Color(0xFFFF453A),
  );

  static Color canvasColor(Brightness brightness, {bool trueBlack = false, bool isGlass = false}) =>
      brightness == Brightness.dark ? darkCanvas : lightCanvas;

  static Color cardColor(Brightness brightness, {bool isGlass = false}) =>
      brightness == Brightness.dark ? darkCard : lightCard;

  static Color glassBorderColor(Brightness brightness) =>
      brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.black.withValues(alpha: 0.08);

  static Color dividerColor(Brightness brightness) =>
      brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.10)
          : Colors.black.withValues(alpha: 0.07);
}

ThemeData applyOneUiTheme(
  ThemeData base, {
  required bool isDark,
  bool trueBlack = false,
  AppUiStyle uiStyle = AppUiStyle.liquidGlass,
}) {
  final isGlass = uiStyle == AppUiStyle.liquidGlass;
  final brightness = isDark ? Brightness.dark : Brightness.light;
  final canvas = OneUiColors.canvasColor(brightness, trueBlack: trueBlack, isGlass: isGlass);
  final card = OneUiColors.cardColor(brightness, isGlass: isGlass);
  final menuBg = isDark ? const Color(0xFF222226) : Colors.white;
  final border = OneUiColors.glassBorderColor(brightness);
  final divider = OneUiColors.dividerColor(brightness);
  final switchActive = isGlass
      ? (isDark ? OneUiColors.darkGreen : OneUiColors.lightGreen)
      : base.colorScheme.primary;
  final cardRadius = isGlass ? 20.0 : OneUiRadii.card;

  final scheme = base.colorScheme.copyWith(
    surface: canvas,
    surfaceContainerLowest: isDark ? Colors.black : Colors.white,
    surfaceContainerLow: card,
    surfaceContainer: card,
    surfaceContainerHigh: isDark ? OneUiColors.darkCardHigh : const Color(0xFFE5E5EA),
  );

  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
    canvasColor: canvas,
    appBarTheme: AppBarTheme(
      systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      backgroundColor: canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: scheme.onSurface,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
        letterSpacing: isGlass ? -0.3 : 0,
      ),
    ),
    cardTheme: CardThemeData(
      color: card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: menuBg,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OneUiRadii.dialog),
        side: BorderSide(color: border),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      showDragHandle: false,
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(menuBg),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(12),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 6)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: border),
          ),
        ),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: menuBg,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: isDark ? OneUiColors.darkCardHigh : const Color(0xFFE5E5EA),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),
    dividerTheme: DividerThemeData(
      color: divider,
      thickness: 1,
      space: 1,
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OneUiRadii.tile),
      ),
    ),
    switchTheme: SwitchThemeData(
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return scheme.onSurface.withValues(alpha: 0.35);
        }
        return Colors.white;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return switchActive;
        }
        return isDark
            ? Colors.white.withValues(alpha: 0.22)
            : const Color(0xFF787880).withValues(alpha: 0.24);
      }),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackOutlineWidth: const WidgetStatePropertyAll(0),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: card,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        side: BorderSide(color: border),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 2,
      highlightElevation: 4,
      backgroundColor: isGlass ? (isDark ? const Color(0xFF222226) : Colors.white) : null,
      foregroundColor: isGlass ? scheme.primary : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: isGlass ? BorderSide(color: border) : BorderSide.none,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(BorderSide(color: divider)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary.withValues(alpha: isDark ? 0.28 : 0.14);
          }
          return isDark ? OneUiColors.darkCardHigh : const Color(0xFFE5E5EA);
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return scheme.onSurface;
        }),
      ),
    ),
  );
}
