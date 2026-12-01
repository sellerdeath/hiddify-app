import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppUiStyle {
  oneUi,
  liquidGlass;

  String get label => switch (this) {
    AppUiStyle.oneUi => 'One UI 9 (Samsung)',
    AppUiStyle.liquidGlass => 'Liquid Glass (iOS / macOS)',
  };

  String get subtitle => switch (this) {
    AppUiStyle.oneUi => 'Контрастные карточки, динамический цвет Android',
    AppUiStyle.liquidGlass => 'Матовое стекло, светлая и тёмная темы без динамического цвета',
  };
}

class UiStyleNotifier extends StateNotifier<AppUiStyle> {
  UiStyleNotifier(this._prefs) : super(_load(_prefs));

  static const _prefKey = 'fork_ui_style';
  final SharedPreferences _prefs;

  static AppUiStyle _load(SharedPreferences prefs) {
    final saved = prefs.getString(_prefKey);
    if (saved == AppUiStyle.oneUi.name) return AppUiStyle.oneUi;
    return AppUiStyle.liquidGlass;
  }

  Future<void> setStyle(AppUiStyle style) async {
    await _prefs.setString(_prefKey, style.name);
    state = style;
  }
}

final uiStyleProvider = StateNotifierProvider<UiStyleNotifier, AppUiStyle>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider).requireValue;
  return UiStyleNotifier(prefs);
});
