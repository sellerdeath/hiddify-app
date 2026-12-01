import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Loads and caches the Liquid Glass GLSL FragmentProgram for Impeller's ImageFilter.shader.
/// Automatically falls back to null on Skia/Windows where ImageFilter.isShaderFilterSupported is false.
class LiquidGlassShaderCache {
  static ui.FragmentProgram? _program;
  static Future<ui.FragmentProgram?>? _loading;

  static bool get isSupported => ui.ImageFilter.isShaderFilterSupported;

  static ui.FragmentProgram? get program => _program;

  static Future<ui.FragmentProgram?> ensureLoaded() {
    if (!isSupported) return Future.value(null);
    if (_program != null) return Future.value(_program);
    return _loading ??= ui.FragmentProgram.fromAsset('assets/shaders/liquid_glass.frag')
        .then<ui.FragmentProgram?>((p) {
          _program = p;
          return p;
        })
        .catchError((Object e) {
          debugPrint('LiquidGlassShaderCache failed to load shader: $e');
          return null;
        });
  }

  /// Creates an Impeller backdrop ImageFilter with edge lensing + chromatic dispersion.
  /// Returns null if unsupported or still loading.
  static ui.ImageFilter? createFilter({
    required double radius,
    required bool isDark,
  }) {
    if (!isSupported || _program == null) return null;
    try {
      final shader = _program!.fragmentShader();
      // Indices 0 and 1 are uSize (vec2), populated automatically by ImageFilter.shader.
      shader.setFloat(2, radius);
      shader.setFloat(3, isDark ? 1.0 : 0.0);
      return ui.ImageFilter.shader(shader);
    } catch (_) {
      return null;
    }
  }
}
