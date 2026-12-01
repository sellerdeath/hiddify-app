import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class OneUiRadii {
  static const double card = 24;
  static const double dialog = 28;
  static const double sheet = 28;
  static const double pill = 32;
  static const double tile = 18;
}

abstract final class OneUiColors {
  static const Color lightCanvas = Color(0xFFF2F2F7);
  static const Color lightCard = Colors.white;

  static const Color darkCanvas = Color(0xFF0A0A0D);
  static const Color darkTrueBlackCanvas = Colors.black;
  static const Color darkCard = Color(0xFF1C1C20);
  static const Color darkCardHigh = Color(0xFF26262C);

  static Color canvasColor(Brightness brightness, {bool trueBlack = false}) {
    if (brightness == Brightness.dark) {
      return trueBlack ? darkTrueBlackCanvas : darkCanvas;
    }
    return lightCanvas;
  }

  static Color cardColor(Brightness brightness) =>
      brightness == Brightness.dark ? darkCard : lightCard;

  static Color dividerColor(Brightness brightness) =>
      brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.06);
}

/// Applies Samsung One UI 9 / 9.5 visual styling (large radii, high-contrast grouped cards,
/// clean surfaces, pill buttons and switches) while preserving the active dynamic ColorScheme.
ThemeData applyOneUiTheme(
  ThemeData base, {
  required bool isDark,
  bool trueBlack = false,
}) {
  final brightness = isDark ? Brightness.dark : Brightness.light;
  final canvas = OneUiColors.canvasColor(brightness, trueBlack: trueBlack);
  final card = OneUiColors.cardColor(brightness);
  final divider = OneUiColors.dividerColor(brightness);
  final scheme = base.colorScheme.copyWith(
    surface: canvas,
    surfaceContainerLowest: isDark ? Colors.black : Colors.white,
    surfaceContainerLow: card,
    surfaceContainer: card,
    surfaceContainerHigh: isDark ? OneUiColors.darkCardHigh : const Color(0xFFEAEAF0),
  );

  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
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
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OneUiRadii.card),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OneUiRadii.dialog),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      showDragHandle: false,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: isDark ? OneUiColors.darkCardHigh : const Color(0xFFF2F2F7),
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
          return scheme.onSurface.withValues(alpha: 0.3);
        }
        return Colors.white;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return scheme.primary;
        }
        return isDark
            ? Colors.white.withValues(alpha: 0.24)
            : Colors.black.withValues(alpha: 0.20);
      }),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackOutlineWidth: const WidgetStatePropertyAll(0),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OneUiRadii.card),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OneUiRadii.card),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OneUiRadii.card),
        ),
        side: BorderSide(color: divider),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 2,
      highlightElevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(BorderSide(color: divider)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary.withValues(alpha: isDark ? 0.26 : 0.16);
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
      color: card,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.transparent,
      indicatorShape: const StadiumBorder(),
      indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.14),
      selectedIconTheme: IconThemeData(color: scheme.primary),
      unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      selectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
        color: scheme.primary,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
  );
}
