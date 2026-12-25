import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../models/lyrics_font.dart';
import '../models/lyrics_style.dart';

/// 歌词字体解析与在线字体下载/缓存。
///
/// 在线字体从 Google Fonts 获取（CSS 中的 TTF 地址），下载后放到应用
/// 文档目录并缓存；不依赖 google_fonts 包，避免把全部 Google 字体元数据
/// 编进 APK 造成体积膨胀。
class LyricsFontService {
  LyricsFontService._();

  static final LyricsFontService instance = LyricsFontService._();

  static const _fontCssBase = 'https://fonts.googleapis.com/css2?family=';
  // Google Fonts 在旧 Android UA 下返回 TTF，而不是 woff2/woff。
  static const _fontUserAgent =
      'Mozilla/5.0 (Linux; U; Android 2.2; en-us; Nexus One Build/FRF91) '
      'AppleWebKit/533.1 (KHTML, like Gecko) Version/4.0 Mobile Safari/533.1';

  final Map<String, String> _resolvedOnline = {};
  bool _previewsLoaded = false;

  String previewFamilyFor(String family) {
    final safe = family.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    return 'LyricsPreview_$safe';
  }

  /// 加载随 APK 预存的在线字体小样（只包含“Aa 风花”几个字），
  /// 用真实字形展示字体预览，不需要等待完整字体下载。
  Future<void> ensurePreviewFontsLoaded() async {
    if (_previewsLoaded) return;
    final loaders = <Future<void>>[];
    for (final font in lyricsVisibleOnlineFonts) {
      final safe = font.family.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
      loaders.add(() async {
        try {
          final data = await rootBundle.load('assets/font_previews/$safe.ttf');
          final loader = FontLoader(previewFamilyFor(font.family));
          loader.addFont(Future<ByteData>.value(data));
          await loader.load();
        } catch (_) {
          // 缺少某个预览文件时使用系统字体回退。
        }
      }());
    }
    await Future.wait(loaders);
    _previewsLoaded = true;
  }

  Future<Set<String>> fontPickerData() async {
    await ensurePreviewFontsLoaded();
    return cachedOnlineFamilies();
  }

  /// 返回实际可用的 fontFamily。
  String resolveFamily(LyricsStyleSettings settings) {
    if (settings.fontSource != LyricsFontSource.online) {
      return settings.fontFamily;
    }
    return _resolvedOnline[settings.fontFamily] ?? settings.fontFamily;
  }

  /// 副歌词字体；统一字体开启时以主歌词字体为准。
  String resolveSecondaryFamily(LyricsStyleSettings settings) {
    if (settings.unifiedFont) return resolveFamily(settings);
    if (settings.secondaryFontSource != LyricsFontSource.online) {
      return settings.secondaryFontFamily;
    }
    return _resolvedOnline[settings.secondaryFontFamily] ??
        settings.secondaryFontFamily;
  }

  /// 主歌词字体缺少某些字形（例如中文）时，优先使用副歌词字体作为回退。
  List<String>? mainFontFallback(LyricsStyleSettings settings) {
    if (settings.unifiedFont) return null;
    final main = resolveFamily(settings);
    final secondary = resolveSecondaryFamily(settings);
    if (main.isEmpty || secondary.isEmpty || secondary == main) {
      return null;
    }
    return [secondary];
  }

  /// 当前已经下载/加载的在线字体 family 集合。
  Future<Set<String>> cachedOnlineFamilies() async {
    final result = <String>{};
    try {
      final dir = await _cacheDir();
      for (final font in lyricsVisibleOnlineFonts) {
        if (_resolvedOnline.containsKey(font.family)) {
          result.add(font.family);
          continue;
        }
        final file = File('${dir.path}/${_cacheName(font.family)}');
        if (await file.exists()) {
          result.add(font.family);
        }
      }
    } catch (_) {
      // 缓存目录异常时按“都未缓存”处理。
    }
    return result;
  }

  /// 下载/读取缓存并注册 Google Fonts 字体。失败返回 false。
  Future<bool> prepareOnlineFont(String family) async {
    if (family.trim().isEmpty) return false;
    if (!lyricsVisibleOnlineFonts.any((font) => font.family == family)) {
      return false;
    }
    try {
      final cacheDir = await _cacheDir();
      final cacheFile = File('${cacheDir.path}/${_cacheName(family)}');
      Uint8List? bytes;
      if (await cacheFile.exists()) {
        final cached = await cacheFile.readAsBytes();
        if (_looksLikeFont(cached)) {
          bytes = cached;
        }
      }
      if (bytes == null) {
        final url = await _resolveTtfUrl(family);
        bytes = await _download(url);
        if (!_looksLikeFont(bytes)) {
          throw const FormatException('下载内容不是有效的字体文件');
        }
        await cacheFile.writeAsBytes(bytes, flush: true);
      }
      await _loadFont(family, bytes);
      _resolvedOnline[family] = _runtimeFamily(family);
      return true;
    } catch (_) {
      _resolvedOnline.remove(family);
      return false;
    }
  }

  String _runtimeFamily(String family) {
    final safe = family.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    return 'LyricsOnline_$safe';
  }

  String _cacheName(String family) {
    final safe = family.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    return '$safe.ttf';
  }

  bool _looksLikeFont(Uint8List bytes) {
    if (bytes.length < 4) return false;
    final b0 = bytes[0];
    final b1 = bytes[1];
    final b2 = bytes[2];
    final b3 = bytes[3];
    if (b0 == 0 && b1 == 1 && b2 == 0 && b3 == 0) return true;
    final magic = String.fromCharCodes([b0, b1, b2, b3]);
    return magic == 'OTTO' || magic == 'ttcf' || magic == 'true';
  }

  Future<Directory> _cacheDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/lyrics_fonts');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> _resolveTtfUrl(String family) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final uri = Uri.parse('$_fontCssBase${Uri.encodeQueryComponent(family)}');
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 15));
      request.headers.set(HttpHeaders.userAgentHeader, _fontUserAgent);
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      final css = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw HttpException('字体 CSS 请求失败：${response.statusCode}');
      }
      final match = RegExp(
        r"url\((https://fonts\.gstatic\.com/[^)]+\.ttf)\)",
      ).firstMatch(css);
      if (match == null) {
        throw const FormatException('未找到字体 TTF 地址');
      }
      return match.group(1)!;
    } finally {
      client.close(force: true);
    }
  }

  Future<Uint8List> _download(String url) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      request.headers.set(HttpHeaders.userAgentHeader, _fontUserAgent);
      final response = await request.close().timeout(
        const Duration(seconds: 30),
      );
      if (response.statusCode != 200) {
        throw HttpException('字体下载失败：${response.statusCode}');
      }
      final chunks = <int>[];
      await for (final chunk in response.timeout(const Duration(seconds: 30))) {
        chunks.addAll(chunk);
      }
      return Uint8List.fromList(chunks);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _loadFont(String family, Uint8List bytes) async {
    final loader = FontLoader(_runtimeFamily(family));
    loader.addFont(
      Future<ByteData>.value(
        ByteData.view(bytes.buffer, bytes.offsetInBytes, bytes.lengthInBytes),
      ),
    );
    await loader.load();
  }
}
