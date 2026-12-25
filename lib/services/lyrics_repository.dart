import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/lyrics.dart';
import 'lyrics_parser.dart';

/// 歌词私有存储（v2.0.0）。
///
/// 导入成功后把原始歌词文件复制到应用私有目录，播放时只从这里读取；
/// 不依赖外部文件路径，后续导出时再显式写回用户选择的目录。
class LyricsRepository {
  LyricsRepository._();

  static const _folderName = 'lyrics';

  static Future<Directory> _lyricsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, _folderName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static String keyForSong(String audioFilePath) {
    return sha1.convert(utf8.encode(audioFilePath)).toString();
  }

  static String _extensionFor(LyricsFormat format) {
    switch (format) {
      case LyricsFormat.flf:
        return '.flf';
      case LyricsFormat.lrc:
        return '.lrc';
      case LyricsFormat.srt:
        return '.srt';
      case LyricsFormat.vtt:
        return '.vtt';
      case LyricsFormat.ass:
        return '.ass';
      case LyricsFormat.txt:
        return '.txt';
    }
  }

  static Future<LyricsDocument?> loadForSong(String audioFilePath) async {
    final dir = await _lyricsDir();
    final key = keyForSong(audioFilePath);
    File? found;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && p.basename(entity.path).startsWith('$key.')) {
        found = entity;
        break;
      }
    }
    if (found == null) return null;
    try {
      final bytes = await found.readAsBytes();
      return LyricsParser.parseBytes(bytes, fileName: found.path);
    } catch (_) {
      return null;
    }
  }

  /// 解析并导入用户选择的歌词文件；成功时返回解析后的文档。
  static Future<LyricsDocument> importBytes(
    String audioFilePath,
    Uint8List bytes, {
    String fileName = '',
  }) async {
    final document = LyricsParser.parseBytes(bytes, fileName: fileName);
    final dir = await _lyricsDir();
    final key = keyForSong(audioFilePath);
    final extension = _extensionFor(
      LyricsParser.detectFormat(bytes, fileName: fileName),
    );
    final target = File(p.join(dir.path, '$key$extension'));
    final temp = File('${target.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);

    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File &&
          entity.path != target.path &&
          entity.path != temp.path &&
          p.basename(entity.path).startsWith('$key.')) {
        await entity.delete();
      }
    }
    if (await target.exists()) {
      await target.delete();
    }
    await temp.rename(target.path);
    return document;
  }
}
