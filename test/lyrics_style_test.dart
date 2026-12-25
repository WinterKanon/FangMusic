import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fs_music_app/models/lyrics_font.dart';
import 'package:fs_music_app/models/lyrics_style.dart';
import 'package:fs_music_app/services/lyrics_font_service.dart';

void main() {
  test('歌词样式默认值与序列化包含播放动效和行间距', () {
    const style = LyricsStyleSettings();
    expect(style.align, TextAlign.center);
    expect(style.motion, LyricsMotion.charGrow);
    expect(style.fontFamily, '');
    expect(style.fontSource, LyricsFontSource.system);
    expect(style.unifiedFont, true);
    expect(style.secondaryFontFamily, '');
    expect(style.secondaryFontSource, LyricsFontSource.system);
    expect(style.lineSpacing, 26);
    final json = const LyricsStyleSettings(
      motion: LyricsMotion.none,
      fontFamily: 'serif',
      secondaryFontFamily: 'monospace',
      secondaryFontSource: LyricsFontSource.system,
      unifiedFont: false,
      lineSpacing: 0,
    ).toJson();
    expect(json['motion'], 'none');
    expect(json['fontFamily'], 'serif');
    expect(json['unifiedFont'], false);
    expect(json['secondaryFontFamily'], 'monospace');
    expect(json['lineSpacing'], 0);
  });

  test('副歌词字体在统一字体开启时跟随主歌词', () {
    const unified = LyricsStyleSettings(
      fontFamily: 'serif',
      secondaryFontFamily: 'monospace',
      unifiedFont: true,
    );
    expect(LyricsFontService.instance.resolveSecondaryFamily(unified), 'serif');
    const separate = LyricsStyleSettings(
      fontFamily: 'serif',
      secondaryFontFamily: 'monospace',
      unifiedFont: false,
    );
    expect(
      LyricsFontService.instance.resolveSecondaryFamily(separate),
      'monospace',
    );
    expect(
      LyricsFontService.instance.mainFontFallback(separate),
      ['monospace'],
    );
    expect(LyricsFontService.instance.mainFontFallback(unified), isNull);
  });

  test('歌词样式读取时限制旧版本异常范围', () {
    final style = LyricsStyleSettings.fromJson({
      'motion': 'none',
      'fontFamily': 'serif',
      'fontSource': 'bundled',
      'unifiedFont': false,
      'secondaryFontFamily': 'serif',
      'secondaryFontSource': 'bundled',
      'lineSpacing': -5,
      'secondarySpacing': 99,
      'mainFontSize': 2,
    });
    expect(style.motion, LyricsMotion.none);
    expect(style.fontFamily, 'serif');
    expect(style.fontSource, LyricsFontSource.bundled);
    expect(style.unifiedFont, false);
    expect(style.secondaryFontFamily, 'serif');
    expect(style.secondaryFontSource, LyricsFontSource.bundled);
    expect(style.lineSpacing, 0);
    expect(style.secondarySpacing, 16);
    expect(style.mainFontSize, 8);
  });
}
