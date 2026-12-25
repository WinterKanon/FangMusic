import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/lyrics_style.dart';

/// 歌词样式持久化服务（v2.0.0）。
class LyricsStyleService extends ChangeNotifier {
  LyricsStyleService._();

  static final LyricsStyleService instance = LyricsStyleService._();

  static const _prefsKey = 'lyrics_style_v1';

  LyricsStyleSettings _settings = const LyricsStyleSettings();
  bool _loaded = false;
  Timer? _saveTimer;

  LyricsStyleSettings get settings => _settings;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          _settings = LyricsStyleSettings.fromJson(
            Map<String, dynamic>.from(decoded),
          );
          notifyListeners();
        }
      }
    } catch (_) {
      // 读取失败时保持默认样式，不阻塞播放页。
    }
  }

  Future<void> update(LyricsStyleSettings value) async {
    _settings = value;
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), _persist);
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(_settings.toJson()));
    } catch (_) {
      // 持久化失败不阻止本次预览。
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}
