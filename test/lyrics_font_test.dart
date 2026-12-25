import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fs_music_app/models/lyrics_font.dart';
import 'package:fs_music_app/services/lyrics_font_service.dart';

void main() {
  test('字体候选列表数量正确', () {
    final uniqueFamilies = lyricsOnlineFonts
        .map((font) => '${font.source.name}:${font.family}')
        .toSet();
    expect(uniqueFamilies.length, lyricsOnlineFonts.length);
    expect(lyricsOnlineFonts.length, 90);
    expect(allLyricsFonts.length, 100);
  });

  test('90 个在线字体都有预存预览字形', () {
    final actual = Directory('assets/font_previews')
        .listSync()
        .whereType<File>()
        .map((file) => file.uri.pathSegments.last)
        .toSet();
    final expected = lyricsVisibleOnlineFonts
        .map(
          (font) =>
              '${font.family.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')}.ttf',
        )
        .toSet();
    expect(actual, expected);
    expect(actual.length, 90);
  });

  test('未知在线字体返回下载失败', () async {
    final ok = await LyricsFontService.instance.prepareOnlineFont(
      'No Such Font',
    );
    expect(ok, isFalse);
  });
}
