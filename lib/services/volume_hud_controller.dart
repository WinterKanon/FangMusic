import 'dart:async';

import 'package:flutter/foundation.dart';

import 'volume_key_service.dart';

enum VolumeHudSource { icon, physical }

/// 全局音量 HUD 控制器（v1.3.0）
///
/// - 点击音符按钮：显示双音量条，手动交互；不自动消失；
/// - 物理音量键（音量微调开启）：显示双音量条，停止操作 2 秒后消失。
class VolumeHudController extends ChangeNotifier {
  static final VolumeHudController instance = VolumeHudController._();
  VolumeHudController._();

  static const autoHideDelay = Duration(seconds: 2);

  bool _visible = false;
  VolumeHudSource _source = VolumeHudSource.icon;
  double? _systemPercent;
  Timer? _hideTimer;

  bool get visible => _visible;
  VolumeHudSource get source => _source;
  double? get systemPercent => _systemPercent;

  double get appPercent => VolumeKeyService.instance.volume * 100;

  /// AppBar 音符按钮：切换；再次点击关闭。
  void toggleForIcon() {
    if (_visible) {
      hide();
    } else {
      _show(VolumeHudSource.icon);
    }
  }

  /// 物理音量键（音量微调开启时）：显示/刷新，并在停止操作 2 秒后隐藏。
  void showForPhysical() {
    _show(VolumeHudSource.physical);
    _hideTimer?.cancel();
    _hideTimer = Timer(autoHideDelay, hide);
  }

  /// 拖动/触摸 HUD 时延长物理按键 HUD 的显示时间。
  void touch() {
    if (_visible && _source == VolumeHudSource.physical) {
      _hideTimer?.cancel();
      _hideTimer = Timer(autoHideDelay, hide);
    }
  }

  void _show(VolumeHudSource source) {
    final changed = !_visible || _source != source;
    _visible = true;
    _source = source;
    if (source == VolumeHudSource.icon) {
      _hideTimer?.cancel();
      _hideTimer = null;
    }
    if (changed) notifyListeners();
    _refreshSystemVolume();
  }

  Future<void> _refreshSystemVolume() async {
    final p = await VolumeKeyService.instance.getSystemVolumePercent();
    if (!_visible) return;
    if (p != _systemPercent) {
      _systemPercent = p;
      notifyListeners();
    }
  }

  Future<void> setSystemPercent(double percent) async {
    final p = await VolumeKeyService.instance.setSystemVolumePercent(percent);
    if (!_visible) return;
    if (p != null) {
      _systemPercent = p;
      notifyListeners();
    }
    touch();
  }

  void hide() {
    _hideTimer?.cancel();
    _hideTimer = null;
    if (!_visible) return;
    _visible = false;
    notifyListeners();
  }
}
