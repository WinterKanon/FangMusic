import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/lyrics.dart';

enum LyricsFormat { flf, lrc, srt, vtt, ass, txt }

class LyricsParseException implements Exception {
  final String message;
  const LyricsParseException(this.message);

  @override
  String toString() => message;
}

/// 歌词格式解析器（v2.0.0 基础版）。
///
/// - FLF 1.0/1.1：重点格式，严格校验二进制头、CRC、gzip 和行数据；
/// - LRC/SRT/VTT/ASS/TXT：按常见文本格式作兼容读取；
/// - 当前 UI 只使用行级时间和译文，逐字/注音字段先保留在模型中。
class LyricsParser {
  LyricsParser._();

  static LyricsFormat detectFormat(Uint8List bytes, {String fileName = ''}) {
    final ext = _extension(fileName);
    switch (ext) {
      case '.flf':
        return LyricsFormat.flf;
      case '.lrc':
        return LyricsFormat.lrc;
      case '.srt':
        return LyricsFormat.srt;
      case '.vtt':
        return LyricsFormat.vtt;
      case '.ass':
      case '.ssa':
        return LyricsFormat.ass;
      case '.txt':
        return LyricsFormat.txt;
      case '.krc':
      case '.qrc':
        throw const LyricsParseException('KRC/QRC 暂为试验格式，当前版本尚未开放');
    }

    if (bytes.length >= 4 &&
        bytes[0] == 0x46 &&
        bytes[1] == 0x4C &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x31) {
      return LyricsFormat.flf;
    }

    final text = _decodeText(bytes);
    if (text.trimLeft().startsWith('WEBVTT')) return LyricsFormat.vtt;
    if (text.contains('[Events]') || text.contains('Dialogue:')) {
      return LyricsFormat.ass;
    }
    if (text.contains('-->')) return LyricsFormat.srt;
    if (RegExp(r'\[\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?\]').hasMatch(text)) {
      return LyricsFormat.lrc;
    }
    return LyricsFormat.txt;
  }

  static LyricsDocument parseBytes(Uint8List bytes, {String fileName = ''}) {
    final format = detectFormat(bytes, fileName: fileName);
    switch (format) {
      case LyricsFormat.flf:
        return _parseFlf(bytes);
      case LyricsFormat.lrc:
        return _parseLrc(_decodeText(bytes));
      case LyricsFormat.srt:
        return _parseSrt(_decodeText(bytes));
      case LyricsFormat.vtt:
        return _parseVtt(_decodeText(bytes));
      case LyricsFormat.ass:
        return _parseAss(_decodeText(bytes));
      case LyricsFormat.txt:
        return _parseTxt(_decodeText(bytes));
    }
  }

  static String _extension(String fileName) {
    final name = fileName.toLowerCase();
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot);
  }

  static String _decodeText(Uint8List bytes) {
    var text = utf8.decode(bytes);
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    return text;
  }

  //==================== FLF ====================

  static int _readUint32(ByteData data, int offset) =>
      data.getUint32(offset, Endian.little);

  static int _crc32(Uint8List bytes) {
    var crc = 0xFFFFFFFF;
    for (final b in bytes) {
      crc ^= b;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 1) != 0 ? ((crc >> 1) ^ 0xEDB88320) : (crc >> 1);
      }
    }
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  static LyricsDocument _parseFlf(Uint8List bytes) {
    if (bytes.length < 16) {
      throw const LyricsParseException('FLF 文件太短，不是有效的 FLF');
    }
    final data = ByteData.sublistView(bytes);
    final magic = String.fromCharCodes(bytes.sublist(0, 4));
    if (magic != 'FLF1') {
      throw const LyricsParseException('FLF 魔数不正确');
    }
    final major = data.getUint8(4);
    if (major != 1) {
      throw LyricsParseException('不支持的 FLF 主版本：$major');
    }
    final flags = data.getUint8(6);
    if ((flags & 0xF8) != 0) {
      throw LyricsParseException('FLF 包含未知 flags：0x${flags.toRadixString(16)}');
    }
    final bodyLength = _readUint32(data, 8);
    final expectedCrc = _readUint32(data, 12);
    if (bytes.length < 16 + bodyLength) {
      throw const LyricsParseException('FLF body 长度不足（文件被截断）');
    }
    final body = Uint8List.sublistView(bytes, 16, 16 + bodyLength);
    if (_crc32(body) != expectedCrc) {
      throw const LyricsParseException('FLF CRC 校验失败（文件损坏）');
    }

    late List<int> rawJson;
    try {
      rawJson = (flags & 0x01) != 0 ? gzip.decode(body) : body;
    } catch (_) {
      throw const LyricsParseException('FLF gzip 解压失败');
    }

    late Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(utf8.decode(rawJson));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException();
      }
      payload = decoded;
    } on LyricsParseException {
      rethrow;
    } catch (e) {
      throw LyricsParseException('FLF JSON 解析失败：$e');
    }

    final rawMeta = payload['meta'];
    final meta = rawMeta is Map
        ? Map<String, dynamic>.from(rawMeta)
        : <String, dynamic>{};
    final rawLines = payload['lines'];
    if (rawLines is! List || rawLines.isEmpty) {
      throw const LyricsParseException('FLF 没有任何歌词行');
    }

    final offsetMs = (meta['offsetMs'] as num?)?.toInt() ?? 0;
    final trLang = meta['trLang'] as String? ?? '';
    final roScheme = meta['roScheme'] as String? ?? '';
    final lines = <LyricsLine>[];
    var previousStart = -1;

    for (var li = 0; li < rawLines.length; li++) {
      final rawLine = rawLines[li];
      if (rawLine is! Map) {
        throw LyricsParseException('FLF 第 ${li + 1} 行不是对象');
      }
      final lineMap = Map<String, dynamic>.from(rawLine);
      final start = (lineMap['t'] as num?)?.toInt() ?? -1;
      if (start < 0 || start <= previousStart) {
        throw LyricsParseException('FLF 第 ${li + 1} 行时间不合法或未递增');
      }
      previousStart = start;

      final rawUnits = lineMap['chars'];
      final units = <LyricsUnit>[];
      if (rawUnits is List) {
        var lastOffset = -1;
        for (var ci = 0; ci < rawUnits.length; ci++) {
          final rawUnit = rawUnits[ci];
          if (rawUnit is! Map) {
            throw LyricsParseException('FLF 第 ${li + 1} 行第 ${ci + 1} 个单元不是对象');
          }
          final unitMap = Map<String, dynamic>.from(rawUnit);
          final offset = (unitMap['o'] as num?)?.toInt() ?? -1;
          if (offset < 0 || offset <= lastOffset) {
            throw LyricsParseException(
              'FLF 第 ${li + 1} 行第 ${ci + 1} 个单元偏移不合法或未递增',
            );
          }
          lastOffset = offset;
          units.add(
            LyricsUnit(
              text: unitMap['c']?.toString() ?? '',
              offsetMs: offset,
              durationMs: (unitMap['d'] as num?)?.toInt() ?? 0,
              punct: unitMap['p']?.toString() ?? '',
              reading: unitMap['a']?.toString() ?? '',
              kind: unitMap['t']?.toString() ?? '',
              lang: unitMap['lang']?.toString() ?? '',
            ),
          );
        }
      }

      var text = lineMap['text']?.toString() ?? '';
      final pre = lineMap['pre']?.toString() ?? '';
      if (text.isEmpty) {
        text = pre + units.map((unit) => '${unit.text}${unit.punct}').join();
      } else if (pre.isNotEmpty && !text.startsWith(pre)) {
        text = '$pre$text';
      }

      var translation = lineMap['tr']?.toString() ?? '';
      if (translation.isEmpty) {
        final trs = lineMap['trs'];
        if (trs is Map && trs.isNotEmpty) {
          final preferred = trLang.isNotEmpty ? trs[trLang]?.toString() : null;
          translation = preferred?.isNotEmpty == true
              ? preferred!
              : trs.values
                    .map((value) => value?.toString() ?? '')
                    .firstWhere((value) => value.isNotEmpty, orElse: () => '');
        }
      }

      var reading = lineMap['ro']?.toString() ?? '';
      if (reading.isEmpty) {
        final ros = lineMap['ros'];
        if (ros is Map && ros.isNotEmpty) {
          final preferred = roScheme.isNotEmpty
              ? ros[roScheme]?.toString()
              : null;
          reading = preferred?.isNotEmpty == true
              ? preferred!
              : ros.values
                    .map((value) => value?.toString() ?? '')
                    .firstWhere((value) => value.isNotEmpty, orElse: () => '');
        }
      }

      lines.add(
        LyricsLine(
          startMs: start,
          durationMs: (lineMap['d'] as num?)?.toInt() ?? 0,
          text: text,
          translation: translation,
          reading: reading,
          type: lineMap['type']?.toString() ?? 'lyric',
          pre: pre,
          label: lineMap['label']?.toString() ?? '',
          lang: lineMap['lang']?.toString() ?? '',
          units: units,
        ),
      );
    }

    final docDuration = (meta['durationMs'] as num?)?.toInt() ?? 0;
    _fillDurations(lines, docDuration);

    return LyricsDocument(
      format: 'flf',
      title: meta['title']?.toString() ?? '',
      artist: meta['artist']?.toString() ?? '',
      album: meta['album']?.toString() ?? '',
      lang: meta['lang']?.toString() ?? '',
      trLang: trLang,
      roScheme: roScheme,
      source: meta['source']?.toString() ?? '',
      offsetMs: offsetMs,
      durationMs: docDuration,
      lines: lines,
    );
  }

  //==================== LRC ====================

  static final _lrcTime = RegExp(r'\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]');
  static final _lrcOffset = RegExp(
    r'\[offset:\s*([+-]?\d+)\s*\]',
    caseSensitive: false,
  );
  static final _enhancedTag = RegExp(
    r'<(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?>',
  );

  static LyricsDocument _parseLrc(String raw) {
    var title = '';
    var artist = '';
    var album = '';
    var offset = 0;
    final entries = <LyricsLine>[];

    final offsetMatch = _lrcOffset.firstMatch(raw);
    if (offsetMatch != null) {
      offset = int.tryParse(offsetMatch.group(1) ?? '') ?? 0;
    }

    for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final meta = RegExp(
        r'^\[(ti|ar|al|by|offset):(.*)\]$',
        caseSensitive: false,
      ).firstMatch(line);
      if (meta != null) {
        final key = meta.group(1)!.toLowerCase();
        final value = meta.group(2)!.trim();
        if (key == 'ti') title = value;
        if (key == 'ar') artist = value;
        if (key == 'al') album = value;
        continue;
      }

      final matches = _lrcTime.allMatches(line).toList();
      if (matches.isEmpty) continue;
      var text = line.replaceAll(_lrcTime, '').trim();
      text = text.replaceAll(_enhancedTag, '').trim();
      if (text.isEmpty) continue;
      for (final match in matches) {
        final ms = _lrcTimestamp(match, 1, 2, 3);
        entries.add(LyricsLine(startMs: ms, text: text));
      }
    }

    if (entries.isEmpty) {
      throw const LyricsParseException('LRC 中没有可解析的歌词行');
    }
    entries.sort((a, b) => a.startMs.compareTo(b.startMs));
    _fillDurations(entries, 0);

    return LyricsDocument(
      format: 'lrc',
      title: title,
      artist: artist,
      album: album,
      offsetMs: offset,
      lines: entries,
    );
  }

  //==================== SRT / VTT ====================

  static final _srtTime = RegExp(
    r'(\d{1,3}):(\d{1,2}):(\d{1,2})[,.](\d{1,3})\s*-->\s*'
    r'(\d{1,3}):(\d{1,2}):(\d{1,2})[,.](\d{1,3})',
  );

  static LyricsDocument _parseSrt(String raw) {
    return _parseCueText(raw, format: 'srt');
  }

  static LyricsDocument _parseVtt(String raw) {
    return _parseCueText(raw, format: 'vtt');
  }

  static LyricsDocument _parseCueText(String raw, {required String format}) {
    final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final blocks = normalized.split(RegExp(r'\n\s*\n'));
    final lines = <LyricsLine>[];

    for (final block in blocks) {
      final blockLines = block
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      if (blockLines.isEmpty) continue;
      var timeIndex = blockLines.indexWhere((line) => _srtTime.hasMatch(line));
      if (timeIndex < 0) continue;
      final timeMatch = _srtTime.firstMatch(blockLines[timeIndex])!;
      final start = _clockTimestamp(timeMatch, 1, 2, 3, 4);
      final end = _clockTimestamp(timeMatch, 5, 6, 7, 8);
      final textLines = blockLines
          .skip(timeIndex + 1)
          .map((line) => line.replaceAll(RegExp(r'<[^>]+>'), '').trim())
          .where((line) => line.isNotEmpty)
          .toList();
      if (textLines.isEmpty) continue;
      lines.add(
        LyricsLine(
          startMs: start,
          durationMs: end - start > 0 ? end - start : 0,
          text: textLines.first,
          translation: textLines.skip(1).join('\n'),
        ),
      );
    }

    if (lines.isEmpty) {
      throw LyricsParseException('$format 中没有可解析的歌词行');
    }
    lines.sort((a, b) => a.startMs.compareTo(b.startMs));
    _fillDurations(lines, 0);
    return LyricsDocument(format: format, lines: lines);
  }

  //==================== ASS ====================

  static LyricsDocument _parseAss(String raw) {
    var inEvents = false;
    var fields = <String>[];
    final lines = <LyricsLine>[];
    for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.startsWith('[')) {
        inEvents = line.toLowerCase() == '[events]';
        continue;
      }
      if (!inEvents) continue;
      if (line.toLowerCase().startsWith('format:')) {
        fields = line
            .substring(line.indexOf(':') + 1)
            .split(',')
            .map((value) => value.trim().toLowerCase())
            .toList();
        continue;
      }
      if (!line.toLowerCase().startsWith('dialogue:') || fields.isEmpty) {
        continue;
      }
      final body = line.substring(line.indexOf(':') + 1).trim();
      final parts = body.split(',');
      if (parts.length < fields.length) continue;
      final startIndex = fields.indexOf('start');
      final endIndex = fields.indexOf('end');
      final textIndex = fields.indexOf('text');
      if (startIndex < 0 || endIndex < 0 || textIndex < 0) continue;
      final start = _parseAssTime(parts[startIndex]);
      final end = _parseAssTime(parts[endIndex]);
      var text = parts.sublist(textIndex).join(',');
      text = text.replaceAll(RegExp(r'\{[^}]*\}'), '');
      text = text.replaceAll(r'\N', '\n').replaceAll(r'\n', '\n').trim();
      if (text.isEmpty) continue;
      final textLines = text
          .split('\n')
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList();
      if (textLines.isEmpty) continue;
      lines.add(
        LyricsLine(
          startMs: start,
          durationMs: end > start ? end - start : 0,
          text: textLines.first,
          translation: textLines.skip(1).join('\n'),
        ),
      );
    }
    if (lines.isEmpty) {
      throw const LyricsParseException('ASS 中没有可解析的 Dialogue 歌词行');
    }
    lines.sort((a, b) => a.startMs.compareTo(b.startMs));
    _fillDurations(lines, 0);
    return LyricsDocument(format: 'ass', lines: lines);
  }

  //==================== TXT ====================

  static LyricsDocument _parseTxt(String raw) {
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) => LyricsLine(startMs: -1, text: line))
        .toList();
    if (lines.isEmpty) {
      throw const LyricsParseException('文本中没有歌词行');
    }
    return LyricsDocument(format: 'txt', lines: lines);
  }

  //==================== 时间工具 ====================

  static int _lrcTimestamp(
    RegExpMatch match,
    int minuteGroup,
    int secondGroup,
    int fractionGroup,
  ) {
    final minutes = int.parse(match.group(minuteGroup)!);
    final seconds = int.parse(match.group(secondGroup)!);
    final fraction = match.group(fractionGroup) ?? '';
    final ms = fraction.isEmpty
        ? 0
        : int.parse(fraction.padRight(3, '0').substring(0, 3));
    return minutes * 60 * 1000 + seconds * 1000 + ms;
  }

  static int _clockTimestamp(
    RegExpMatch match,
    int hourGroup,
    int minuteGroup,
    int secondGroup,
    int fractionGroup,
  ) {
    final hours = int.parse(match.group(hourGroup)!);
    final minutes = int.parse(match.group(minuteGroup)!);
    final seconds = int.parse(match.group(secondGroup)!);
    final fraction = match.group(fractionGroup) ?? '';
    final ms = fraction.isEmpty
        ? 0
        : int.parse(fraction.padRight(3, '0').substring(0, 3));
    return ((hours * 60 + minutes) * 60 + seconds) * 1000 + ms;
  }

  static int _parseAssTime(String value) {
    final match = RegExp(
      r'(\d+):(\d{2}):(\d{2})[.](\d{1,3})',
    ).firstMatch(value.trim());
    if (match == null) return 0;
    return _clockTimestamp(match, 1, 2, 3, 4);
  }

  static void _fillDurations(List<LyricsLine> lines, int documentDurationMs) {
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      var duration = line.durationMs;
      if (duration <= 0 && line.startMs >= 0) {
        if (i + 1 < lines.length && lines[i + 1].startMs > line.startMs) {
          duration = lines[i + 1].startMs - line.startMs;
        } else if (documentDurationMs > line.startMs) {
          duration = documentDurationMs - line.startMs;
        }
      }
      lines[i] = LyricsLine(
        startMs: line.startMs,
        durationMs: duration,
        text: line.text,
        translation: line.translation,
        reading: line.reading,
        type: line.type,
        pre: line.pre,
        label: line.label,
        lang: line.lang,
        units: line.units,
      );
    }
  }
}
