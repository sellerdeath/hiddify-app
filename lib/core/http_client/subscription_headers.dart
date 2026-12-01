import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class SubscriptionHeaderDefaults {
  static const String happUserAgent = 'Happ/3.0.0/android';
  static const String deviceOs = 'Android';
  static const String fallbackDeviceVerOs = '14';
  static const String deviceModel = 'Samsung Galaxy';

  static const String keyEmulateHapp = 'fork_sub_emulate_happ';
  static const String keyCustomUserAgent = 'fork_sub_custom_ua';
  static const String keyDeviceHwid = 'fork_sub_device_hwid';

  /// Matches Remnawave Panel v3.0+ and XTLS HWID requirements (10-64 chars, Latin letters, digits, =, -).
  static final RegExp hwidPattern = RegExp(r'^[a-zA-Z0-9=-]{10,64}$');

  static bool isValidHwid(String value) => hwidPattern.hasMatch(value.trim());
}

class SubscriptionHeaderConfig {
  const SubscriptionHeaderConfig({
    required this.emulateHapp,
    required this.customUserAgent,
    required this.hwid,
    this.deviceVerOs = SubscriptionHeaderDefaults.fallbackDeviceVerOs,
  });

  final bool emulateHapp;
  final String customUserAgent;
  final String hwid;
  final String deviceVerOs;

  String get effectiveUserAgent =>
      customUserAgent.trim().isNotEmpty ? customUserAgent.trim() : SubscriptionHeaderDefaults.happUserAgent;

  /// Builds HTTP headers strictly for subscription download/update requests.
  /// Returns null when Happ emulation is disabled and no custom User-Agent is set.
  Map<String, dynamic>? buildHeaders() {
    final manualUa = customUserAgent.trim();
    if (!emulateHapp) {
      return manualUa.isNotEmpty ? {'User-Agent': manualUa} : null;
    }

    return {
      'User-Agent': effectiveUserAgent,
      'x-hwid': hwid,
      'x-device-os': SubscriptionHeaderDefaults.deviceOs,
      'x-ver-os': deviceVerOs,
      'x-device-model': SubscriptionHeaderDefaults.deviceModel,
    };
  }
}

class SubscriptionHeadersNotifier extends StateNotifier<SubscriptionHeaderConfig> {
  SubscriptionHeadersNotifier(this._prefs)
    : super(
        SubscriptionHeaderConfig(
          emulateHapp: _prefs.getBool(SubscriptionHeaderDefaults.keyEmulateHapp) ?? true,
          customUserAgent: _prefs.getString(SubscriptionHeaderDefaults.keyCustomUserAgent) ?? '',
          hwid: _loadOrCreateHwid(_prefs),
        ),
      ) {
    _loadRealOsVersion();
  }

  static const _platformChannel = MethodChannel('com.hiddify.app/platform');

  final SharedPreferences _prefs;

  static String _loadOrCreateHwid(SharedPreferences prefs) {
    final existing = prefs.getString(SubscriptionHeaderDefaults.keyDeviceHwid);
    if (existing != null && SubscriptionHeaderDefaults.isValidHwid(existing)) {
      return existing.trim();
    }
    final generated = const Uuid().v4();
    prefs.setString(SubscriptionHeaderDefaults.keyDeviceHwid, generated);
    return generated;
  }

  Future<void> _loadRealOsVersion() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final version = await _platformChannel.invokeMethod<String>('os_version');
      if (version != null && version.trim().isNotEmpty && mounted) {
        state = SubscriptionHeaderConfig(
          emulateHapp: state.emulateHapp,
          customUserAgent: state.customUserAgent,
          hwid: state.hwid,
          deviceVerOs: version.trim(),
        );
      }
    } catch (_) {
      // Keep fallback version if platform channel is unavailable.
    }
  }

  Future<void> setEmulateHapp(bool value) async {
    await _prefs.setBool(SubscriptionHeaderDefaults.keyEmulateHapp, value);
    state = SubscriptionHeaderConfig(
      emulateHapp: value,
      customUserAgent: state.customUserAgent,
      hwid: state.hwid,
      deviceVerOs: state.deviceVerOs,
    );
  }

  Future<void> setCustomUserAgent(String value) async {
    final trimmed = value.trim();
    await _prefs.setString(SubscriptionHeaderDefaults.keyCustomUserAgent, trimmed);
    state = SubscriptionHeaderConfig(
      emulateHapp: state.emulateHapp,
      customUserAgent: trimmed,
      hwid: state.hwid,
      deviceVerOs: state.deviceVerOs,
    );
  }

  Future<bool> setCustomHwid(String value) async {
    final trimmed = value.trim();
    if (!SubscriptionHeaderDefaults.isValidHwid(trimmed)) return false;
    await _prefs.setString(SubscriptionHeaderDefaults.keyDeviceHwid, trimmed);
    state = SubscriptionHeaderConfig(
      emulateHapp: state.emulateHapp,
      customUserAgent: state.customUserAgent,
      hwid: trimmed,
      deviceVerOs: state.deviceVerOs,
    );
    return true;
  }

  Future<void> resetHwid() async {
    final generated = const Uuid().v4();
    await _prefs.setString(SubscriptionHeaderDefaults.keyDeviceHwid, generated);
    state = SubscriptionHeaderConfig(
      emulateHapp: state.emulateHapp,
      customUserAgent: state.customUserAgent,
      hwid: generated,
      deviceVerOs: state.deviceVerOs,
    );
  }
}

final subscriptionHeadersProvider =
    StateNotifierProvider<SubscriptionHeadersNotifier, SubscriptionHeaderConfig>((ref) {
      final prefs = ref.watch(sharedPreferencesProvider).requireValue;
      return SubscriptionHeadersNotifier(prefs);
    });
