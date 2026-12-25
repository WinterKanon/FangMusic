import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fs_music_app/services/lyrics_parser.dart';
import 'package:fs_music_app/services/lyrics_repository.dart';

Uint8List _flf(Map<String, dynamic> payload, {bool gzipBody = true}) {
  final jsonBytes = utf8.encode(jsonEncode(payload));
  final body = gzipBody
      ? gzip.encode(jsonBytes)
      : Uint8List.fromList(jsonBytes);
  final header = ByteData(16);
  header.setUint8(0, 0x46);
  header.setUint8(1, 0x4C);
  header.setUint8(2, 0x46);
  header.setUint8(3, 0x31);
  header.setUint8(4, 1);
  header.setUint8(5, 0);
  header.setUint8(6, gzipBody ? 0x01 : 0x00);
  header.setUint8(7, 0);
  header.setUint32(8, body.length, Endian.little);
  header.setUint32(12, _crc32(body), Endian.little);
  return Uint8List.fromList([...header.buffer.asUint8List(), ...body]);
}

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final b in bytes) {
    crc ^= b;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? ((crc >> 1) ^ 0xEDB88320) : (crc >> 1);
    }
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

Map<String, dynamic> _samplePayload() => {
  'flf': '1.1',
  'meta': {
    'durationMs': 8000,
    'title': '示例',
    'artist': 'Demo',
    'lang': 'zh',
    'trLang': 'en',
    'offsetMs': 100,
  },
  'style': {'unit': 'char', 'mode': 'wipe'},
  'lines': [
    {'t': 0, 'd': 200, 'type': 'credit', 'label': '歌名', 'text': '示例'},
    {
      't': 1000,
      'd': 2000,
      'text': '你好世界',
      'tr': 'Hello world',
      'chars': [
        {'c': '你', 'o': 0, 'd': 300},
        {'c': '好', 'o': 300, 'd': 300},
        {'c': '世', 'o': 600, 'd': 300},
        {'c': '界', 'o': 900, 'd': 1100},
      ],
    },
    {'t': 3000, 'd': 5000, 'text': '第二行', 'tr': 'Second line'},
  ],
};

void main() {
  test('FLF 1.1 读取 gzip、CRC、译文和逐字字段', () {
    final doc = LyricsParser.parseBytes(
      _flf(_samplePayload()),
      fileName: 'a.flf',
    );
    expect(doc.format, 'flf');
    expect(doc.offsetMs, 100);
    expect(doc.title, '示例');
    expect(doc.lines.length, 3);
    expect(doc.lines[0].type, 'credit');
    expect(doc.lines[1].text, '你好世界');
    expect(doc.lines[1].translation, 'Hello world');
    expect(doc.lines[1].units.length, 4);
    expect(doc.lines[1].units.first.offsetMs, 0);
    expect(doc.displayLines.length, 3);
    expect(doc.displayLines.first.type, 'credit');
    expect(doc.displayLines[1].text, '你好世界');
  });

  test('FLF 未压缩 body 也可读取', () {
    final doc = LyricsParser.parseBytes(
      _flf(_samplePayload(), gzipBody: false),
      fileName: 'b.flf',
    );
    expect(doc.lines.length, 3);
  });

  test('FLF CRC 损坏会报错而不是返回半份歌词', () {
    final bytes = _flf(_samplePayload());
    bytes[bytes.length - 1] ^= 0xFF;
    expect(
      () => LyricsParser.parseBytes(bytes, fileName: 'bad.flf'),
      throwsA(isA<LyricsParseException>()),
    );
  });

  test('LRC 支持多时间戳、偏移和增强标签清理', () {
    final doc = LyricsParser.parseBytes(
      Uint8List.fromList(
        utf8.encode('''
[ti:测试]
[offset:500]
[00:01.00][00:10.50]你好 <00:01.50>世界
[00:03.000]第二行
'''),
      ),
      fileName: 'a.lrc',
    );
    expect(doc.title, '测试');
    expect(doc.offsetMs, 500);
    expect(doc.lines.length, 3);
    expect(doc.lines.first.startMs, 1000);
    expect(doc.lines.first.text, '你好 世界');
    expect(doc.lines[1].startMs, 3000);
    expect(doc.lines[2].startMs, 10500);
  });

  test('SRT、VTT、ASS 基础解析', () {
    final srt = LyricsParser.parseBytes(
      Uint8List.fromList(
        utf8.encode('''
1
00:00:01,000 --> 00:00:02,000
第一行
翻译一

2
00:00:02.000 --> 00:00:03.000
第二行
'''),
      ),
      fileName: 'a.srt',
    );
    expect(srt.lines.length, 2);
    expect(srt.lines.first.text, '第一行');
    expect(srt.lines.first.translation, '翻译一');

    final vtt = LyricsParser.parseBytes(
      Uint8List.fromList(
        utf8.encode('''
WEBVTT

00:00:01.000 --> 00:00:02.000
Hello
'''),
      ),
      fileName: 'a.vtt',
    );
    expect(vtt.lines.single.text, 'Hello');

    final ass = LyricsParser.parseBytes(
      Uint8List.fromList(
        utf8.encode('''
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,{\\i1}你好\\N世界
'''),
      ),
      fileName: 'a.ass',
    );
    expect(ass.lines.single.startMs, 1000);
    expect(ass.lines.single.text, '你好');
    expect(ass.lines.single.translation, '世界');
  });

  test('TXT 可导入为无时间轴歌词', () {
    final doc = LyricsParser.parseBytes(
      Uint8List.fromList(utf8.encode('第一行\n第二行')),
      fileName: 'a.txt',
    );
    expect(doc.lines.length, 2);
    expect(doc.hasTimedLines, isFalse);
    expect(doc.displayLines.length, 2);
  });

  test('按 magic 识别没有扩展名的 FLF', () {
    final bytes = _flf(_samplePayload());
    expect(LyricsParser.detectFormat(bytes), LyricsFormat.flf);
    expect(LyricsParser.parseBytes(bytes).format, 'flf');
  });

  test('歌曲歌词私有文件名稳定', () {
    expect(
      LyricsRepository.keyForSong('E:/music/a.mp3'),
      LyricsRepository.keyForSong('E:/music/a.mp3'),
    );
    expect(
      LyricsRepository.keyForSong('E:/music/a.mp3'),
      isNot(LyricsRepository.keyForSong('E:/music/b.mp3')),
    );
  });
}
