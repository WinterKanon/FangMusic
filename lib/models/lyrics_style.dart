import 'package:flutter/material.dart';

import 'lyrics_font.dart';

enum LyricsMotion { none, charGrow }

/// 歌词样式设置（v2.0.0）。
///
/// 全部样式保存在本机 SharedPreferences，默认跟随当前主题和明暗模式。
class LyricsStyleSettings {
  final TextAlign align;
  final LyricsMotion motion;
  final String fontFamily;
  final LyricsFontSource fontSource;
  final bool unifiedFont;
  final String secondaryFontFamily;
  final LyricsFontSource secondaryFontSource;
  final double mainFontSize;
  final double secondaryFontSize;

  /// 模糊强度，0 表示不模糊，数值越大越模糊。
  final double blur;

  /// 歌词行之间的间距。
  final double lineSpacing;

  /// 主歌词与副歌词、以及两条副歌词之间的间距。
  final double secondarySpacing;

  /// 主歌词自定义颜色 ARGB；null 表示跟随主题。
  final int? mainColorValue;

  /// 副歌词自定义颜色 ARGB；null 表示跟随主题。
  final int? secondaryColorValue;

  const LyricsStyleSettings({
    this.align = TextAlign.center,
    this.motion = LyricsMotion.charGrow,
    this.fontFamily = '',
    this.fontSource = LyricsFontSource.system,
    this.unifiedFont = true,
    this.secondaryFontFamily = '',
    this.secondaryFontSource = LyricsFontSource.system,
    this.mainFontSize = 16,
    this.secondaryFontSize = 12,
    this.blur = 0,
    this.lineSpacing = 26,
    this.secondarySpacing = 3,
    this.mainColorValue,
    this.secondaryColorValue,
  });

  LyricsStyleSettings copyWith({
    TextAlign? align,
    LyricsMotion? motion,
    String? fontFamily,
    LyricsFontSource? fontSource,
    bool? unifiedFont,
    String? secondaryFontFamily,
    LyricsFontSource? secondaryFontSource,
    double? mainFontSize,
    double? secondaryFontSize,
    double? blur,
    double? lineSpacing,
    double? secondarySpacing,
    int? mainColorValue,
    int? secondaryColorValue,
    bool clearMainColor = false,
    bool clearSecondaryColor = false,
  }) {
    return LyricsStyleSettings(
      align: align ?? this.align,
      motion: motion ?? this.motion,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSource: fontSource ?? this.fontSource,
      unifiedFont: unifiedFont ?? this.unifiedFont,
      secondaryFontFamily: secondaryFontFamily ?? this.secondaryFontFamily,
      secondaryFontSource: secondaryFontSource ?? this.secondaryFontSource,
      mainFontSize: mainFontSize ?? this.mainFontSize,
      secondaryFontSize: secondaryFontSize ?? this.secondaryFontSize,
      blur: blur ?? this.blur,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      secondarySpacing: secondarySpacing ?? this.secondarySpacing,
      mainColorValue: clearMainColor
          ? null
          : (mainColorValue ?? this.mainColorValue),
      secondaryColorValue: clearSecondaryColor
          ? null
          : (secondaryColorValue ?? this.secondaryColorValue),
    );
  }

  Map<String, dynamic> toJson() => {
    'align': align.name,
    'motion': motion.name,
    'fontFamily': fontFamily,
    'fontSource': fontSource.name,
    'unifiedFont': unifiedFont,
    'secondaryFontFamily': secondaryFontFamily,
    'secondaryFontSource': secondaryFontSource.name,
    'mainFontSize': mainFontSize,
    'secondaryFontSize': secondaryFontSize,
    'blur': blur,
    'lineSpacing': lineSpacing,
    'secondarySpacing': secondarySpacing,
    'mainColorValue': mainColorValue,
    'secondaryColorValue': secondaryColorValue,
  };

  factory LyricsStyleSettings.fromJson(Map<String, dynamic> json) {
    TextAlign align = TextAlign.center;
    final alignName = json['align']?.toString();
    for (final value in TextAlign.values) {
      if (value.name == alignName) {
        align = value;
        break;
      }
    }
    LyricsMotion motion = LyricsMotion.charGrow;
    final motionName = json['motion']?.toString();
    for (final value in LyricsMotion.values) {
      if (value.name == motionName) {
        motion = value;
        break;
      }
    }
    LyricsFontSource fontSource = LyricsFontSource.system;
    final sourceName = json['fontSource']?.toString();
    for (final value in LyricsFontSource.values) {
      if (value.name == sourceName) {
        fontSource = value;
        break;
      }
    }
    LyricsFontSource secondaryFontSource = LyricsFontSource.system;
    final secondarySourceName = json['secondaryFontSource']?.toString();
    for (final value in LyricsFontSource.values) {
      if (value.name == secondarySourceName) {
        secondaryFontSource = value;
        break;
      }
    }
    double number(String key, double fallback) {
      final value = json[key];
      return value is num ? value.toDouble() : fallback;
    }

    return LyricsStyleSettings(
      align: align,
      motion: motion,
      fontFamily: json['fontFamily']?.toString() ?? '',
      fontSource: fontSource,
      unifiedFont: json['unifiedFont'] is bool
          ? json['unifiedFont'] as bool
          : true,
      secondaryFontFamily: json['secondaryFontFamily']?.toString() ?? '',
      secondaryFontSource: secondaryFontSource,
      mainFontSize: number('mainFontSize', 16).clamp(8, 26).toDouble(),
      secondaryFontSize: number(
        'secondaryFontSize',
        12,
      ).clamp(8, 22).toDouble(),
      blur: number('blur', 0).clamp(0, 10).toDouble(),
      lineSpacing: number('lineSpacing', 26).clamp(0, 60).toDouble(),
      secondarySpacing: number('secondarySpacing', 3).clamp(0, 16).toDouble(),
      mainColorValue: json['mainColorValue'] is num
          ? (json['mainColorValue'] as num).toInt()
          : null,
      secondaryColorValue: json['secondaryColorValue'] is num
          ? (json['secondaryColorValue'] as num).toInt()
          : null,
    );
  }
}
