import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_playback_service.dart';
import 'volume_hud_controller.dart';

/// 前台音量键微调（v1.2.2 P1）
///
/// 原生 MainActivity 只在 App 有焦点时拦截音量键，Dart 侧按百分比调整
/// App 内部播放音量；锁屏/后台仍走系统媒体音量。
class VolumeKeyService extends ChangeNotifier {
  static final VolumeKeyService instance = VolumeKeyService._();
  VolumeKeyService._();

  static const _channel = MethodChannel('fs_music/volume_keys');
  static const _kEnabled = 'volume_key_enabled';
  static const _kStep = 'volume_key_step';
  static const _kVolume = 'volume_key_app_volume';

  bool _enabled = false;
  double _step = 0.02;
  double _volume = 1.0;
  bool _initialized = false;

  bool get enabled => _enabled;
  double get step => _step;
  double get volume => _volume;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_kEnabled) ?? false;
      _step = (prefs.getDouble(_kStep) ?? 0.02).clamp(0.01, 0.10);
      _volume = (prefs.getDouble(_kVolume) ?? 1.0).clamp(0.0, 1.0);
    } catch (_) {}
    await _initChannel();
    _applyVolume();
    notifyListeners();
  }

  Future<void> _initChannel() async {
    if (_initialized) return;
    _initialized = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'adjust') {
        final up = call.arguments == 'up';
        adjust(up ? 1 : -1);
        return true;
      }
      return null;
    });
    await _setNativeEnabled(_enabled);
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    await _setNativeEnabled(value);
    await _save();
    notifyListeners();
  }

  Future<void> setStep(double value) async {
    _step = value.clamp(0.01, 0.10);
    await _save();
    notifyListeners();
  }

  /// 0.0–1.0；限制在合法范围并立即应用
  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    _applyVolume();
    await _save();
    notifyListeners();
  }

  void adjust(int direction) {
    if (!_enabled) return;
    VolumeHudController.instance.showForPhysical();
    final next = (_volume + _step * direction).clamp(0.0, 1.0);
    if (next == _volume) return;
    _volume = next;
    _applyVolume();
    _save();
    notifyListeners();
  }

  /// 读取系统媒体音量百分比（档位 / 最大档位）；无法读取返回 null。
  Future<double?> getSystemVolumePercent() async {
    try {
      final v = await _channel.invokeMethod<num>('getSystemVolumePercent');
      return v?.toDouble().clamp(0.0, 100.0);
    } catch (_) {
      return null;
    }
  }

  /// 设置系统媒体音量百分比；返回设置后的百分比，失败返回 null。
  Future<double?> setSystemVolumePercent(double percent) async {
    try {
      final v = await _channel.invokeMethod<num>(
        'setSystemVolumePercent',
        percent.clamp(0.0, 100.0),
      );
      return v?.toDouble().clamp(0.0, 100.0);
    } catch (_) {
      return null;
    }
  }

  Future<void> resetVolume() => setVolume(1.0);

  void _applyVolume() {
    AudioPlaybackService.instance.setAppVolume(_volume);
  }

  Future<void> _setNativeEnabled(bool value) async {
    try {
      await _channel.invokeMethod('setEnabled', value);
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kEnabled, _enabled);
      await prefs.setDouble(_kStep, _step);
      await prefs.setDouble(_kVolume, _volume);
    } catch (_) {}
  }
}
