/// 歌词数据模型（v2.0.0 基础版）
///
/// 该模型同时服务于 FLF 1.0/1.1 和 LRC/SRT/VTT/ASS/TXT 等格式。
/// 当前 UI 主要使用行级时间与翻译；逐字/注音字段先完整保留，供后续渲染扩展。
class LyricsUnit {
  final String text;
  final int offsetMs;
  final int durationMs;
  final String punct;
  final String reading;
  final String kind;
  final String lang;

  const LyricsUnit({
    required this.text,
    required this.offsetMs,
    this.durationMs = 0,
    this.punct = '',
    this.reading = '',
    this.kind = '',
    this.lang = '',
  });
}

class LyricsLine {
  /// 行起始时间（绝对毫秒）。未打轴的纯文本为 -1。
  final int startMs;

  /// 行时长（毫秒）；0 表示由下一行或文档时长推算。
  final int durationMs;

  final String text;
  final String translation;
  final String reading;
  final String type;
  final String pre;
  final String label;
  final String lang;
  final List<LyricsUnit> units;

  const LyricsLine({
    required this.startMs,
    this.durationMs = 0,
    this.text = '',
    this.translation = '',
    this.reading = '',
    this.type = 'lyric',
    this.pre = '',
    this.label = '',
    this.lang = '',
    this.units = const [],
  });

  bool get isTimed => startMs >= 0;

  bool get isLyricLike => type != 'credit' && type != 'instr' && type != 'end';
}

class LyricsDocument {
  final String format;
  final String title;
  final String artist;
  final String album;
  final String lang;
  final String trLang;
  final String roScheme;
  final String source;
  final int offsetMs;
  final int durationMs;
  final List<LyricsLine> lines;

  const LyricsDocument({
    required this.format,
    this.title = '',
    this.artist = '',
    this.album = '',
    this.lang = '',
    this.trLang = '',
    this.roScheme = '',
    this.source = '',
    this.offsetMs = 0,
    this.durationMs = 0,
    required this.lines,
  });

  bool get hasTimedLines => lines.any((line) => line.isTimed);

  /// 歌词展示用行：保留制作信息（歌曲名/歌手/专辑等），过滤间奏和结束标记。
  List<LyricsLine> get displayLines => lines
      .where((line) => line.type != 'instr' && line.type != 'end')
      .toList(growable: false);
}
