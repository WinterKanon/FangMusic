import 'package:flutter/material.dart';

import '../models/lyrics_font.dart';
import '../models/lyrics_style.dart';
import '../pages/theme_settings_page.dart';
import '../services/lyrics_font_service.dart';
import '../services/lyrics_style_service.dart';

/// 播放页底部“歌词设置”面板。
///
/// 高度固定为屏幕 40%，宽度与屏幕一致；内容超出时在面板内部滚动。
Future<void> showLyricsSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _LyricsSettingsSheet(),
  );
}

class _LyricsSettingsSheet extends StatelessWidget {
  const _LyricsSettingsSheet();

  @override
  Widget build(BuildContext context) {
    final service = LyricsStyleService.instance;
    final surface = Theme.of(context).colorScheme.surface;
    return SizedBox(
      width: double.infinity,
      height: MediaQuery.sizeOf(context).height * 0.40,
      child: Material(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: AnimatedBuilder(
            animation: service,
            builder: (context, _) {
              final settings = service.settings;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '歌词设置',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '关闭',
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionLabel('对齐方式'),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<TextAlign>(
                              showSelectedIcon: false,
                              expandedInsets: EdgeInsets.zero,
                              segments: const [
                                ButtonSegment(
                                  value: TextAlign.left,
                                  label: Text('左对齐'),
                                  icon: Icon(Icons.format_align_left),
                                ),
                                ButtonSegment(
                                  value: TextAlign.center,
                                  label: Text('居中'),
                                  icon: Icon(Icons.format_align_center),
                                ),
                                ButtonSegment(
                                  value: TextAlign.right,
                                  label: Text('右对齐'),
                                  icon: Icon(Icons.format_align_right),
                                ),
                              ],
                              selected: {settings.align},
                              onSelectionChanged: (selection) {
                                service.update(
                                  settings.copyWith(align: selection.first),
                                );
                              },
                            ),
                          ),
                          const _SectionDivider(),
                          const _SectionLabel('播放动效'),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<LyricsMotion>(
                              showSelectedIcon: false,
                              expandedInsets: EdgeInsets.zero,
                              segments: const [
                                ButtonSegment(
                                  value: LyricsMotion.none,
                                  label: Text('无动效'),
                                ),
                                ButtonSegment(
                                  value: LyricsMotion.charGrow,
                                  label: Text('逐字放大'),
                                ),
                              ],
                              selected: {settings.motion},
                              onSelectionChanged: (selection) {
                                service.update(
                                  settings.copyWith(motion: selection.first),
                                );
                              },
                            ),
                          ),
                          const _SectionDivider(),
                          Row(
                            children: [
                              Text(
                                '字体',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const Spacer(),
                              const Text(
                                '主副歌词同字体',
                                style: TextStyle(fontSize: 10),
                              ),
                              Transform.scale(
                                scale: 0.78,
                                child: Switch(
                                  value: settings.unifiedFont,
                                  onChanged: (value) {
                                    service.update(
                                      settings.copyWith(unifiedFont: value),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              settings.unifiedFont
                                  ? '已开启：副歌词使用主歌词字体。'
                                  : '已关闭：主歌词、副歌词使用各自字体。',
                              style: TextStyle(
                                fontSize: 10,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          _FontRow(
                            label: '主歌词',
                            fonts: lyricsSystemFonts.take(3).toList(),
                            selectedFamily: settings.fontFamily,
                            selectedSource: settings.fontSource,
                            enabled: true,
                            onSelect: (font) {
                              service.update(
                                settings.copyWith(
                                  fontFamily: font.family,
                                  fontSource: font.source,
                                ),
                              );
                            },
                            onMore: () => _showMoreFonts(
                              context,
                              settings,
                              secondary: false,
                            ),
                          ),
                          _FontRow(
                            label: settings.unifiedFont ? '副歌词（跟随主歌词）' : '副歌词',
                            fonts: lyricsSystemFonts.take(3).toList(),
                            selectedFamily: settings.unifiedFont
                                ? settings.fontFamily
                                : settings.secondaryFontFamily,
                            selectedSource: settings.unifiedFont
                                ? settings.fontSource
                                : settings.secondaryFontSource,
                            enabled: !settings.unifiedFont,
                            onSelect: (font) {
                              service.update(
                                settings.copyWith(
                                  secondaryFontFamily: font.family,
                                  secondaryFontSource: font.source,
                                ),
                              );
                            },
                            onMore: () => _showMoreFonts(
                              context,
                              settings,
                              secondary: true,
                            ),
                          ),
                          const _SectionDivider(),
                          const _SectionLabel('字体大小'),
                          _LabeledSlider(
                            label: '主歌词',
                            valueText: settings.mainFontSize.round().toString(),
                            value: settings.mainFontSize,
                            min: 8,
                            max: 26,
                            divisions: 18,
                            onChanged: (value) {
                              service.update(
                                settings.copyWith(mainFontSize: value),
                              );
                            },
                          ),
                          _LabeledSlider(
                            label: '副歌词',
                            valueText: settings.secondaryFontSize
                                .round()
                                .toString(),
                            value: settings.secondaryFontSize,
                            min: 8,
                            max: 22,
                            divisions: 14,
                            onChanged: (value) {
                              service.update(
                                settings.copyWith(secondaryFontSize: value),
                              );
                            },
                          ),
                          const _SectionDivider(),
                          const _SectionLabel('模糊度'),
                          _LabeledSlider(
                            label: '模糊度',
                            valueText: settings.blur.toStringAsFixed(1),
                            value: settings.blur,
                            min: 0,
                            max: 10,
                            divisions: 20,
                            onChanged: (value) {
                              service.update(settings.copyWith(blur: value));
                            },
                          ),
                          const _SectionDivider(),
                          const _SectionLabel('歌词间距'),
                          _LabeledSlider(
                            label: '行间距',
                            valueText: settings.lineSpacing.round().toString(),
                            value: settings.lineSpacing,
                            min: 0,
                            max: 60,
                            divisions: 60,
                            onChanged: (value) {
                              service.update(
                                settings.copyWith(lineSpacing: value),
                              );
                            },
                          ),
                          _LabeledSlider(
                            label: '主副间距',
                            valueText: settings.secondarySpacing
                                .round()
                                .toString(),
                            value: settings.secondarySpacing,
                            min: 0,
                            max: 16,
                            divisions: 16,
                            onChanged: (value) {
                              service.update(
                                settings.copyWith(secondarySpacing: value),
                              );
                            },
                          ),
                          const _SectionDivider(),
                          const _SectionLabel('歌词颜色'),
                          _ColorRow(
                            label: '主歌词',
                            selectedValue: settings.mainColorValue,
                            onPick: (color) {
                              service.update(
                                settings.copyWith(
                                  mainColorValue: color?.toARGB32(),
                                  clearMainColor: color == null,
                                ),
                              );
                            },
                            onCustom: () => _pickCustomColor(
                              context,
                              title: '选择主歌词颜色',
                              onPick: (color) {
                                service.update(
                                  settings.copyWith(
                                    mainColorValue: color.toARGB32(),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 6),
                          _ColorRow(
                            label: '副歌词',
                            selectedValue: settings.secondaryColorValue,
                            onPick: (color) {
                              service.update(
                                settings.copyWith(
                                  secondaryColorValue: color?.toARGB32(),
                                  clearSecondaryColor: color == null,
                                ),
                              );
                            },
                            onCustom: () => _pickCustomColor(
                              context,
                              title: '选择副歌词颜色',
                              onPick: (color) {
                                service.update(
                                  settings.copyWith(
                                    secondaryColorValue: color.toARGB32(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _pickCustomColor(
    BuildContext context, {
    required String title,
    required ValueChanged<Color> onPick,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ColorPickerSheet(
        title: title,
        onPick: onPick,
        presets: ThemeSettingsPage.mergedPresetColors(),
      ),
    );
  }

  Future<void> _showMoreFonts(
    BuildContext context,
    LyricsStyleSettings settings, {
    required bool secondary,
  }) {
    final hostContext = context;
    final selectedFamily = secondary
        ? settings.secondaryFontFamily
        : settings.fontFamily;
    final selectedSource = secondary
        ? settings.secondaryFontSource
        : settings.fontSource;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final colors = Theme.of(sheetContext).colorScheme;
        final online = lyricsVisibleOnlineFonts;
        return FutureBuilder<Set<String>>(
          future: LyricsFontService.instance.fontPickerData(),
          builder: (context, snapshot) {
            final cachedOnline = snapshot.data ?? const <String>{};
            return SizedBox(
              height: MediaQuery.sizeOf(sheetContext).height * 0.82,
              child: Material(
                color: colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                '更多字体',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              secondary ? '副歌词' : '主歌词',
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.primary,
                              ),
                            ),
                            IconButton(
                              tooltip: '关闭',
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () => Navigator.of(sheetContext).pop(),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '系统 ${lyricsSystemFonts.length} · 内置 ${lyricsBundledFonts.length} · '
                            '在线 ${online.length} · 共 ${allLyricsFonts.length} 种',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colors.primary,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '系统字体无需下载；内置字体离线可用；在线字体首次使用需联网下载。',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _FontSection(
                                title: '系统字体',
                                note: '无需下载，不增加安装包体积',
                                fonts: lyricsSystemFonts,
                                selectedFamily: selectedFamily,
                                selectedSource: selectedSource,
                                cachedOnline: cachedOnline,
                                onTap: (font) => _selectFont(
                                  hostContext,
                                  sheetContext,
                                  settings,
                                  font,
                                  secondary: secondary,
                                ),
                              ),
                              _FontSection(
                                title: '内置字体',
                                note: '已打包，离线可用；约12.5MB（上限30MB）',
                                fonts: lyricsBundledFonts,
                                selectedFamily: selectedFamily,
                                selectedSource: selectedSource,
                                cachedOnline: cachedOnline,
                                onTap: (font) => _selectFont(
                                  hostContext,
                                  sheetContext,
                                  settings,
                                  font,
                                  secondary: secondary,
                                ),
                              ),
                              _FontSection(
                                title: '联网字体',
                                note: '来自 Google Fonts；首次使用需下载并缓存，失败会提示',
                                fonts: online,
                                selectedFamily: selectedFamily,
                                selectedSource: selectedSource,
                                cachedOnline: cachedOnline,
                                onTap: (font) => _selectFont(
                                  hostContext,
                                  sheetContext,
                                  settings,
                                  font,
                                  secondary: secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _selectFont(
    BuildContext hostContext,
    BuildContext sheetContext,
    LyricsStyleSettings settings,
    LyricsFontOption font, {
    required bool secondary,
  }) async {
    final nextSettings = secondary
        ? settings.copyWith(
            secondaryFontFamily: font.family,
            secondaryFontSource: font.source,
          )
        : settings.copyWith(fontFamily: font.family, fontSource: font.source);
    await LyricsStyleService.instance.update(nextSettings);
    if (sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }
    if (font.source != LyricsFontSource.online) return;

    // 在线字体不阻塞界面：先关闭窗口，后台下载，完成后刷新字体。
    final ok = await LyricsFontService.instance.prepareOnlineFont(font.family);
    final current = LyricsStyleService.instance.settings;
    final stillSelected = secondary
        ? current.secondaryFontFamily == font.family &&
              current.secondaryFontSource == LyricsFontSource.online
        : current.fontFamily == font.family &&
              current.fontSource == LyricsFontSource.online;
    if (ok) {
      if (stillSelected) {
        // 触发一次通知，让歌词页用已加载的字体重新构建。
        await LyricsStyleService.instance.update(current);
      }
      return;
    }
    if (!stillSelected) return;
    // 下载失败时恢复原字体，保留用户期间修改的其他样式。
    await LyricsStyleService.instance.update(
      secondary
          ? current.copyWith(
              secondaryFontFamily: settings.secondaryFontFamily,
              secondaryFontSource: settings.secondaryFontSource,
            )
          : current.copyWith(
              fontFamily: settings.fontFamily,
              fontSource: settings.fontSource,
            ),
    );
    if (!hostContext.mounted) return;
    await showDialog<void>(
      context: hostContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('字体下载失败'),
        content: Text('无法下载“${font.label}”。请检查网络连接或稍后重试。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 18,
      thickness: 1,
      color: Theme.of(
        context,
      ).colorScheme.outlineVariant.withValues(alpha: 0.45),
    );
  }
}

class _FontRow extends StatelessWidget {
  const _FontRow({
    required this.label,
    required this.fonts,
    required this.selectedFamily,
    required this.selectedSource,
    required this.enabled,
    required this.onSelect,
    required this.onMore,
  });

  final String label;
  final List<LyricsFontOption> fonts;
  final String selectedFamily;
  final LyricsFontSource selectedSource;
  final bool enabled;
  final ValueChanged<LyricsFontOption> onSelect;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final selectedInMore =
        selectedSource != LyricsFontSource.system ||
        !fonts.any((font) => font.family == selectedFamily);
    final tiles = <Widget>[
      for (final font in fonts)
        _FontTile(
          label: font.label,
          family: font.family,
          previewFamily: font.family,
          source: font.source,
          selected:
              selectedSource == LyricsFontSource.system &&
              selectedFamily == font.family,
          onTap: () => onSelect(font),
        ),
      _MoreFontTile(selected: selectedInMore, onTap: onMore),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Opacity(
          opacity: enabled ? 1 : 0.45,
          child: IgnorePointer(
            ignoring: !enabled,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 8.0;
                final itemWidth = (constraints.maxWidth - spacing * 3) / 4;
                return Wrap(
                  spacing: spacing,
                  runSpacing: 8,
                  children: [
                    for (final tile in tiles)
                      SizedBox(width: itemWidth, child: tile),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _FontSection extends StatelessWidget {
  const _FontSection({
    required this.title,
    required this.note,
    required this.fonts,
    required this.selectedFamily,
    required this.selectedSource,
    required this.cachedOnline,
    required this.onTap,
  });

  final String title;
  final String note;
  final List<LyricsFontOption> fonts;
  final String selectedFamily;
  final LyricsFontSource selectedSource;
  final Set<String> cachedOnline;
  final ValueChanged<LyricsFontOption> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.2,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _FontTileGrid(
          fonts: fonts,
          selectedFamily: selectedFamily,
          selectedSource: selectedSource,
          cachedOnline: cachedOnline,
          onTap: onTap,
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

class _FontTileGrid extends StatelessWidget {
  const _FontTileGrid({
    required this.fonts,
    required this.selectedFamily,
    required this.selectedSource,
    required this.cachedOnline,
    required this.onTap,
  });

  final List<LyricsFontOption> fonts;
  final String selectedFamily;
  final LyricsFontSource selectedSource;
  final Set<String> cachedOnline;
  final ValueChanged<LyricsFontOption> onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 8.0;
        final itemWidth = (constraints.maxWidth - spacing * 3) / 4;
        return Wrap(
          spacing: spacing,
          runSpacing: 8,
          children: [
            for (final font in fonts)
              SizedBox(
                width: itemWidth,
                child: _FontTile(
                  label: font.label,
                  family: font.family,
                  previewFamily: font.source == LyricsFontSource.online
                      ? LyricsFontService.instance.previewFamilyFor(font.family)
                      : font.family,
                  source: font.source,
                  showCloud:
                      font.source == LyricsFontSource.online &&
                      !cachedOnline.contains(font.family),
                  selected:
                      selectedSource == font.source &&
                      selectedFamily == font.family,
                  onTap: () => onTap(font),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FontTile extends StatelessWidget {
  const _FontTile({
    required this.label,
    required this.family,
    required this.previewFamily,
    required this.source,
    required this.selected,
    this.showCloud = false,
    required this.onTap,
  });

  final String label;
  final String family;
  final String? previewFamily;
  final LyricsFontSource source;
  final bool selected;
  final bool showCloud;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colors.primary.withValues(alpha: 0.12)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Stack(
          children: [
            Container(
              height: 58,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected ? colors.primary : colors.outlineVariant,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    LyricsFontOption.sampleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily:
                          previewFamily == null || previewFamily!.isEmpty
                          ? null
                          : previewFamily,
                      fontSize: 15,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: selected
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (showCloud && source == LyricsFontSource.online)
              Positioned(
                right: 3,
                top: 3,
                child: Icon(
                  Icons.cloud_download_outlined,
                  size: 11,
                  color: selected
                      ? colors.primary
                      : colors.onSurfaceVariant.withValues(alpha: 0.75),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MoreFontTile extends StatelessWidget {
  const _MoreFontTile({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.more_horiz,
                size: 20,
                color: selected ? colors.primary : colors.onSurface,
              ),
              const SizedBox(height: 3),
              Text(
                '更多字体',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(label, style: const TextStyle(fontSize: 12)),
          ),
          SizedBox(
            width: 32,
            child: Text(
              valueText,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                trackShape: const RoundedRectSliderTrackShape(),
                thumbShape: _RectSliderThumbShape(
                  fillColor: colors.surface,
                  lineColor: colors.onSurface,
                ),
                overlayShape: SliderComponentShape.noOverlay,
                activeTrackColor: colors.onSurface.withValues(alpha: 0.58),
                inactiveTrackColor: colors.onSurface.withValues(alpha: 0.25),
                thumbColor: colors.onSurface,
                showValueIndicator: ShowValueIndicator.never,
              ),
              child: Slider(
                value: value.clamp(min, max).toDouble(),
                min: min,
                max: max,
                divisions: divisions,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RectSliderThumbShape extends SliderComponentShape {
  const _RectSliderThumbShape({
    required this.fillColor,
    required this.lineColor,
  });

  final Color fillColor;
  final Color lineColor;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(22, 14);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 22, height: 14),
      const Radius.circular(4),
    );
    // 用底色盖住滑块内部的轨道线，再画外框和中央圆点。
    context.canvas.drawRRect(rect, Paint()..color = fillColor);
    context.canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = lineColor,
    );
    final dotDiameter = (sliderTheme.trackHeight ?? 2).clamp(1.0, 4.0);
    context.canvas.drawCircle(
      center,
      dotDiameter / 2,
      Paint()..color = lineColor,
    );
  }
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({
    required this.label,
    required this.selectedValue,
    required this.onPick,
    required this.onCustom,
  });

  final String label;
  final int? selectedValue;
  final ValueChanged<Color?> onPick;
  final VoidCallback onCustom;

  static const _colors = <Color>[
    Colors.white,
    Colors.black,
    Colors.grey,
    Colors.red,
    Colors.pink,
    Colors.purple,
    Colors.indigo,
    Colors.blue,
    Colors.cyan,
    Colors.green,
    Colors.orange,
    Colors.amber,
    Colors.brown,
  ];

  static const _colorNames = <String>[
    '白',
    '黑',
    '灰',
    '红',
    '粉',
    '紫',
    '靛',
    '蓝',
    '青',
    '绿',
    '橙',
    '琥珀',
    '棕',
  ];

  @override
  Widget build(BuildContext context) {
    final themeColor = Theme.of(context).colorScheme.primary;
    final selectedCustom =
        selectedValue != null &&
        !_colors.any((color) => color.toARGB32() == selectedValue);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _swatch(
                      context,
                      color: null,
                      themeFallback: themeColor,
                      selected: selectedValue == null,
                      tooltip: '跟随主题',
                      label: '主题',
                      onTap: () => onPick(null),
                    ),
                    for (var i = 0; i < _colors.length; i++)
                      _swatch(
                        context,
                        color: _colors[i],
                        themeFallback: themeColor,
                        selected: selectedValue == _colors[i].toARGB32(),
                        tooltip: _colorNames[i],
                        label: _colorNames[i],
                        onTap: () => onPick(_colors[i]),
                      ),
                    if (selectedCustom)
                      _swatch(
                        context,
                        color: Color(selectedValue!),
                        themeFallback: themeColor,
                        selected: true,
                        tooltip: '当前自定义颜色',
                        label: '自定义',
                        onTap: onCustom,
                      ),
                  ],
                ),
              ),
            ),
            Tooltip(
              message: '自定义颜色',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onCustom,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.palette_outlined,
                        size: 18,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      const SizedBox(height: 1),
                      const Text('自定义', style: TextStyle(fontSize: 9)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _swatch(
    BuildContext context, {
    required Color? color,
    required Color themeFallback,
    required bool selected,
    required String tooltip,
    required String label,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    final surface = colors.surface;
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color ?? themeFallback,
                  border: Border.all(
                    color: selected
                        ? colors.onSurface
                        : colors.outline.withValues(alpha: 0.5),
                    width: selected ? 2.5 : 1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: surface.withValues(alpha: 0.9),
                            spreadRadius: 1,
                            blurRadius: 0,
                          ),
                        ]
                      : null,
                ),
                child: selected
                    ? Icon(
                        Icons.check,
                        size: 16,
                        color: (color ?? themeFallback).computeLuminance() > 0.5
                            ? Colors.black
                            : Colors.white,
                      )
                    : null,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 9,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
