import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_icon_colors.dart';
import '../models/lyrics.dart';
import '../models/lyrics_font.dart';
import '../models/song.dart';
import '../models/theme_palette.dart';
import '../providers/theme_provider.dart';
import '../services/audio_playback_service.dart';
import '../services/lyrics_font_service.dart';
import '../services/lyrics_repository.dart';
import '../services/lyrics_style_service.dart';
import '../services/playlist_service.dart';
import '../services/sleep_timer_service.dart';
import '../widgets/app_background.dart';
import '../widgets/auto_marquee_text.dart';
import '../widgets/lyrics_panel.dart';
import '../widgets/lyrics_settings_sheet.dart';
import '../widgets/play_mode_sheet.dart';
import '../widgets/playback_speed_sheet.dart';
import '../widgets/song_long_press_menu.dart';
import '../widgets/sleep_timer_sheet.dart';
import 'home_play_tasks_page.dart';

/// 播放界面页（v2.0.0 歌词显示与字体）
///
/// 当前实现：导入歌词、播放页歌词显示、滑动选句与 2 秒跟随回滚、歌词样式与主副字体。
/// 后续版本继续桌面歌词、封面替换、歌词偏移与编辑等。
class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  LyricsDocument? _lyrics;
  String? _lyricsSongPath;
  String? _pendingSongPath;
  bool _importingLyrics = false;

  @override
  void initState() {
    super.initState();
    LyricsStyleService.instance.addListener(_onLyricsStyleChanged);
    LyricsStyleService.instance.ensureLoaded().then((_) async {
      if (!mounted) return;
      final style = LyricsStyleService.instance.settings;
      final families = <String>{
        if (style.fontSource == LyricsFontSource.online) style.fontFamily,
        if (style.secondaryFontSource == LyricsFontSource.online)
          style.secondaryFontFamily,
      }..remove('');
      var prepared = false;
      for (final family in families) {
        final ok = await LyricsFontService.instance.prepareOnlineFont(family);
        if (ok) prepared = true;
      }
      if (prepared && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    LyricsStyleService.instance.removeListener(_onLyricsStyleChanged);
    super.dispose();
  }

  void _onLyricsStyleChanged() {
    if (mounted) setState(() {});
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _speedText(double s) {
    final text = s == s.roundToDouble()
        ? s.toStringAsFixed(0)
        : s.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
    return 'x$text 倍';
  }

  void _ensureLyricsForCurrentSong(AudioPlaybackService player) {
    final path = player.currentSong?.audioFilePath;
    if (path == null) return;
    if (path == _lyricsSongPath || path == _pendingSongPath) return;
    _pendingSongPath = path;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadLyrics(path);
    });
  }

  Future<void> _loadLyrics(String path) async {
    final document = await LyricsRepository.loadForSong(path);
    if (!mounted) return;
    if (_pendingSongPath != path) return;
    setState(() {
      _pendingSongPath = null;
      _lyricsSongPath = path;
      _lyrics = document;
    });
  }

  Future<void> _importLyrics() async {
    if (_importingLyrics) return;
    final player = context.read<AudioPlaybackService>();
    final song = player.currentSong;
    if (song == null) {
      _showMessage('请先播放一首歌曲再导入歌词');
      return;
    }

    setState(() => _importingLyrics = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final picked = result.files.single;
      final bytes =
          picked.bytes ??
          (picked.path == null ? null : await File(picked.path!).readAsBytes());
      if (bytes == null) {
        throw const FileSystemException('无法读取所选文件');
      }
      final document = await LyricsRepository.importBytes(
        song.audioFilePath,
        bytes,
        fileName: picked.name,
      );
      if (!mounted) return;
      setState(() {
        _pendingSongPath = null;
        _lyricsSongPath = song.audioFilePath;
        _lyrics = document;
      });
      _showMessage('已导入歌词：${picked.name}');
    } catch (e) {
      if (mounted) {
        _showMessage('歌词导入失败：$e');
      }
    } finally {
      if (mounted) {
        setState(() => _importingLyrics = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlaybackService>();
    final playlist = context.watch<PlaylistService>();
    final sleep = context.watch<SleepTimerService>();
    final song = player.currentSong;
    final total = player.duration;
    final pos = player.position > total ? total : player.position;
    final colors = Theme.of(context).colorScheme;
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final customAccent = themeProvider.palette.colorOf(PaletteItem.accent);
    //主题色为“默认”时：日间黑、夜间白；自定义/推荐主题色时用对应颜色
    final themeColor = customAccent != null
        ? Color(customAccent)
        : themeProvider.isDefaultPreset
        ? (isDark ? Colors.white : Colors.black)
        : themeProvider.presetSeed;
    final songColor = colors.onSurface;
    final iconColors = AppIconColors.of(context);
    final inactiveTrack = Color.lerp(songColor, colors.surface, 0.65)!;

    _ensureLyricsForCurrentSong(player);
    final songPath = song?.audioFilePath;
    final activeLyrics = songPath != null && _lyricsSongPath == songPath
        ? _lyrics
        : null;
    final lyricsStyle = LyricsStyleService.instance.settings;
    final mainFontFamily = LyricsFontService.instance.resolveFamily(
      lyricsStyle,
    );
    final mainFontFallback = LyricsFontService.instance.mainFontFallback(
      lyricsStyle,
    );
    final lyricsLoading =
        songPath != null &&
        _pendingSongPath == songPath &&
        activeLyrics == null;
    final hasLyrics =
        activeLyrics != null && activeLyrics.displayLines.isNotEmpty;
    final metaHeader = hasLyrics
        ? _buildLyricsMetaHeader(
            context,
            activeLyrics,
            lyricsStyle.align,
            mainFontFamily,
            mainFontFallback,
          )
        : null;

    return Stack(
      children: [
        const AppBackground(pageKey: ThemePalette.pageKeyPlayer),
        Scaffold(
          appBar: AppBar(
            title: AutoMarqueeText(song?.name ?? '正在播放'),
            centerTitle: true,
            backgroundColor: Colors.transparent,
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        if (hasLyrics && metaHeader != null) metaHeader,
                        Expanded(
                          child: hasLyrics
                              ? LyricsPanel(
                                  key: ValueKey(songPath ?? ''),
                                  document: activeLyrics,
                                  position: player.position,
                                  isPlaying: player.isPlaying,
                                  highlightColor: themeColor,
                                  style: LyricsStyleService.instance.settings,
                                  loading: lyricsLoading,
                                  error: null,
                                  onSeek: (target) => context
                                      .read<AudioPlaybackService>()
                                      .seek(target),
                                  onPlay: () async {
                                    final service = context
                                        .read<AudioPlaybackService>();
                                    if (!service.isPlaying) {
                                      await service.resume();
                                    }
                                  },
                                )
                              : _buildNoLyricsContent(
                                  context,
                                  song,
                                  colors,
                                  themeColor,
                                ),
                        ),
                        SizedBox(
                          height: 44,
                          child: Row(
                            children: [
                              _lyricTool(
                                context,
                                icon: Icons.lyrics,
                                label: '导入歌词',
                                busy: _importingLyrics,
                                onTap: _importingLyrics || song == null
                                    ? null
                                    : _importLyrics,
                              ),
                              _lyricTool(
                                context,
                                icon: Icons.settings,
                                assetPath: 'assets/icons/lyrics_settings.png',
                                label: '歌词设置',
                                onTap: () => showLyricsSettingsSheet(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: songColor,
                      inactiveTrackColor: inactiveTrack,
                      thumbColor: songColor,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      trackHeight: 2,
                    ),
                    child: Slider(
                      value: total.inMilliseconds == 0
                          ? 0
                          : pos.inMilliseconds
                                .clamp(0, total.inMilliseconds)
                                .toDouble(),
                      max: total.inMilliseconds == 0
                          ? 1
                          : total.inMilliseconds.toDouble(),
                      onChanged: song == null
                          ? null
                          : (v) =>
                                player.seek(Duration(milliseconds: v.round())),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _fmt(pos),
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      Text(
                        _fmt(total),
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: IconButton(
                          iconSize: 44,
                          color: iconColors.previous,
                          tooltip: '上一首',
                          onPressed: song == null ? null : player.playPrevious,
                          icon: const Icon(Icons.skip_previous),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: IconButton(
                          iconSize: 52,
                          color: iconColors.playPause,
                          tooltip: player.isPlaying ? '暂停' : '播放',
                          onPressed: song == null
                              ? null
                              : (player.isPlaying
                                    ? player.pause
                                    : player.resume),
                          icon: Icon(
                            player.isPlaying ? Icons.pause : Icons.play_arrow,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: IconButton(
                          iconSize: 44,
                          color: iconColors.next,
                          tooltip: '下一首',
                          onPressed: song == null ? null : player.playNext,
                          icon: const Icon(Icons.skip_next),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  //底部导航：模式 / 睡眠 / 更多 / 队列
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _nav(
                          context,
                          playlist.mode.icon,
                          playlist.mode.label,
                          () => showPlayModeSheet(context),
                        ),
                        _nav(
                          context,
                          Icons.speed,
                          _speedText(player.playbackSpeed),
                          () => showPlaybackSpeedSheet(context),
                        ),
                        _nav(
                          context,
                          sleep.active ? Icons.bedtime : Icons.bedtime_outlined,
                          sleep.active ? sleep.remainingLabel : '睡眠定时',
                          () => showSleepTimerSheet(context),
                          active: sleep.active,
                        ),
                        _nav(
                          context,
                          Icons.more_horiz,
                          '更多',
                          song == null
                              ? null
                              : () => showSongLongPressMenu(context, song),
                        ),
                        _nav(
                          context,
                          Icons.queue_music,
                          '播放队列',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const HomePlayTasksPage(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoLyricsContent(
    BuildContext context,
    Song? song,
    ColorScheme colors,
    Color themeColor,
  ) {
    return Column(
      children: [
        const Spacer(flex: 2),
        Icon(
          Icons.music_note,
          size: 140,
          color: song == null ? colors.onSurfaceVariant : themeColor,
        ),
        const SizedBox(height: 28),
        Text(
          song?.name ?? '未选择歌曲',
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text('本地音乐', style: TextStyle(color: colors.onSurfaceVariant)),
        const SizedBox(height: 24),
        Text(
          '未设置歌词',
          style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
        ),
        const Spacer(flex: 2),
      ],
    );
  }

  Widget? _buildLyricsMetaHeader(
    BuildContext context,
    LyricsDocument? document,
    TextAlign align,
    String fontFamily,
    List<String>? fontFamilyFallback,
  ) {
    if (document == null) return null;
    final title = document.title.trim();
    final artist = document.artist.trim();
    final album = document.album.trim();
    if (title.isEmpty && artist.isEmpty && album.isEmpty) return null;
    final creditLines = document.lines.where(
      (line) => line.type == 'credit' && line.text.trim().isNotEmpty,
    );
    bool coveredByCredit(List<String> keywords) {
      return creditLines.any((line) {
        final label = line.label.trim().toLowerCase();
        return label.isNotEmpty &&
            keywords.any((keyword) => label.contains(keyword));
      });
    }

    final showTitle =
        title.isNotEmpty && !coveredByCredit(const ['歌名', '歌曲', '标题', 'title']);
    final showArtist =
        artist.isNotEmpty &&
        !coveredByCredit(const ['歌手', '艺术家', '演唱', 'artist']);
    final showAlbum =
        album.isNotEmpty && !coveredByCredit(const ['专辑', 'album']);
    if (!showTitle && !showArtist && !showAlbum) return null;
    final parts = <String>[if (showArtist) artist, if (showAlbum) album];
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showTitle)
            SizedBox(
              width: double.infinity,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: align,
                style: TextStyle(
                  fontFamily: fontFamily.isEmpty ? null : fontFamily,
                  fontFamilyFallback: fontFamilyFallback,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (parts.isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: Text(
                parts.join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: align,
                style: TextStyle(
                  fontFamily: fontFamily.isEmpty ? null : fontFamily,
                  fontFamilyFallback: fontFamilyFallback,
                  fontSize: 11,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _lyricTool(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    String? assetPath,
    bool busy = false,
  }) {
    final base = Theme.of(context).colorScheme.onSurface;
    final color = onTap == null ? base.withValues(alpha: 0.38) : base;
    Widget iconWidget = Icon(icon, size: 20, color: color);
    if (assetPath != null) {
      iconWidget = Image.asset(
        assetPath,
        width: 20,
        height: 20,
        color: color,
        errorBuilder: (_, _, _) => Icon(icon, size: 20, color: color),
      );
    }
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : iconWidget,
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(fontSize: 10, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nav(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback? onTap, {
    bool active = false,
  }) {
    final c = active
        ? AppIconColors.of(context).mode
        : Theme.of(context).colorScheme.onSurface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: c),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                color: c,
                fontWeight: active ? FontWeight.bold : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
