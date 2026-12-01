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
  static const double card = 26;
  static const double dialog = 28;
  static const double sheet = 28;
  static const double pill = 34;
  static const double tile = 20;
}

abstract final class OneUiColors {
  // Apple Liquid Glass fixed Light & Dark palettes (no Material You dynamic color)
  static const Color lightAccent = Color(0xFF007AFF);
  static const Color darkAccent = Color(0xFF0A84FF);
  static const Color lightGreen = Color(0xFF34C759);
  static const Color darkGreen = Color(0xFF30D158);

  // One UI solid surfaces
  static const Color oneUiLightCanvas = Color(0xFFF2F2F7);
  static const Color oneUiLightCard = Colors.white;
  static const Color oneUiDarkCanvas = Color(0xFF0A0A0D);
  static const Color oneUiDarkCard = Color(0xFF1C1C20);
  static const Color darkCardHigh = Color(0xFF26262C);

  // Liquid Glass translucent surfaces
  static const Color glassLightCanvas = Color(0xFFEEF3FB);
  static const Color glassLightCard = Color(0xCCFFFFFF);
  static const Color glassDarkCanvas = Color(0xFF060912);
  static const Color glassDarkCard = Color(0x9E192030);

  static final ColorScheme liquidLightScheme = ColorScheme.fromSeed(
    seedColor: lightAccent,
    primary: lightAccent,
    onPrimary: Colors.white,
    secondary: const Color(0xFF5856D6),
    surface: glassLightCanvas,
    onSurface: const Color(0xFF0B1220),
    onSurfaceVariant: const Color(0xFF556070),
    error: const Color(0xFFFF3B30),
  );

  static final ColorScheme liquidDarkScheme = ColorScheme.fromSeed(
    seedColor: darkAccent,
    brightness: Brightness.dark,
    primary: darkAccent,
    onPrimary: Colors.white,
    secondary: const Color(0xFF5E5CE6),
    surface: glassDarkCanvas,
    onSurface: const Color(0xFFF3F6FC),
    onSurfaceVariant: const Color(0xFF9BA7BC),
    error: const Color(0xFFFF453A),
  );

  static Color canvasColor(Brightness brightness, {bool trueBlack = false, bool isGlass = false}) {
    if (brightness == Brightness.dark) {
      if (trueBlack) return Colors.black;
      return isGlass ? glassDarkCanvas : oneUiDarkCanvas;
    }
    return isGlass ? glassLightCanvas : oneUiLightCanvas;
  }

  static Color cardColor(Brightness brightness, {bool isGlass = false}) {
    if (brightness == Brightness.dark) {
      return isGlass ? glassDarkCard : oneUiDarkCard;
    }
    return isGlass ? glassLightCard : oneUiLightCard;
  }

  static Color glassBorderColor(Brightness brightness) =>
      brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.white.withValues(alpha: 0.85);

  static Color dividerColor(Brightness brightness) =>
      brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.09)
          : const Color(0xFF0B1220).withValues(alpha: 0.07);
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
  final dialogBg = isGlass
      ? (isDark ? const Color(0xE8161C2A) : const Color(0xF0FFFFFF))
      : card;
  final glassBorder = OneUiColors.glassBorderColor(brightness);
  final divider = OneUiColors.dividerColor(brightness);
  final switchActive = isGlass
      ? (isDark ? OneUiColors.darkGreen : OneUiColors.lightGreen)
      : base.colorScheme.primary;

  final scheme = base.colorScheme.copyWith(
    surface: canvas,
    surfaceContainerLowest: isDark ? Colors.black : Colors.white,
    surfaceContainerLow: card,
    surfaceContainer: card,
    surfaceContainerHigh: isDark
        ? (isGlass ? const Color(0xCC242D40) : OneUiColors.darkCardHigh)
        : (isGlass ? const Color(0xDCE5EEFC) : const Color(0xFFEAEAF0)),
  );

  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: isGlass ? Colors.transparent : canvas,
    canvasColor: canvas,
    appBarTheme: AppBarTheme(
      systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      backgroundColor: Colors.transparent,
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
        borderRadius: BorderRadius.circular(OneUiRadii.card),
        side: isGlass ? BorderSide(color: glassBorder) : BorderSide.none,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dialogBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OneUiRadii.dialog),
        side: isGlass ? BorderSide(color: glassBorder) : BorderSide.none,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      showDragHandle: false,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: isGlass
          ? (isDark ? Colors.white.withValues(alpha: 0.10) : Colors.white.withValues(alpha: 0.72))
          : (isDark ? OneUiColors.darkCardHigh : const Color(0xFFF2F2F7)),
      side: isGlass ? BorderSide(color: glassBorder) : BorderSide.none,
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
            : const Color(0xFF787880).withValues(alpha: 0.22);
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
        side: isGlass ? BorderSide(color: glassBorder) : BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        side: BorderSide(color: isGlass ? glassBorder : divider),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: isGlass ? 0 : 2,
      highlightElevation: isGlass ? 2 : 4,
      backgroundColor: isGlass
          ? (isDark ? const Color(0xD61D2638) : const Color(0xE8FFFFFF))
          : null,
      foregroundColor: isGlass ? scheme.primary : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: isGlass ? BorderSide(color: glassBorder) : BorderSide.none,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(BorderSide(color: isGlass ? glassBorder : divider)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary.withValues(alpha: isDark ? 0.26 : 0.16);
          }
          if (isGlass) {
            return isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.55);
          }
          return isDark ? OneUiColors.darkCardHigh : const Color(0xFFF2F2F7);
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return scheme.onSurface;
        }),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: dialogBg,
      surfaceTintColor: Colors.transparent,
      elevation: isGlass ? 8 : 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: isGlass ? BorderSide(color: glassBorder) : BorderSide.none,
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.transparent,
      indicatorShape: const StadiumBorder(),
      indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.24 : 0.15),
      selectedIconTheme: IconThemeData(color: scheme.primary),
      unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      selectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
        color: scheme.primary,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
  );
}
