import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/lyrics.dart';
import '../models/lyrics_style.dart';
import '../services/lyrics_font_service.dart';

/// 播放页歌词区域（v2.0.0）。
///
/// 交互约定：
/// - 当前播放行默认跟随并居中；
/// - 第一句/最后一句分别停在中上/中下位置；
/// - 用户滑动后出现区域选中框、行时间和右侧播放按钮；
/// - 暂停时保持用户滑动位置；
/// - 播放时 2 秒后回到当前播放行；
/// - 2 秒内点击播放按钮，跳到选中区域所在行并继续播放。
class LyricsPanel extends StatefulWidget {
  const LyricsPanel({
    super.key,
    required this.document,
    required this.position,
    required this.isPlaying,
    required this.onSeek,
    required this.onPlay,
    required this.style,
    this.highlightColor,
    this.loading = false,
    this.error,
  });

  final LyricsDocument? document;
  final Duration position;
  final bool isPlaying;
  final Future<void> Function(Duration target) onSeek;
  final Future<void> Function() onPlay;
  final LyricsStyleSettings style;
  final Color? highlightColor;
  final bool loading;
  final String? error;

  @override
  State<LyricsPanel> createState() => _LyricsPanelState();
}

class _LyricsPanelState extends State<LyricsPanel> {
  /// 选中行左侧时间文字的中点、右侧播放图标的中点：
  /// 歌词正文可以延伸到这两个位置，而不必停在整段时间/图标之外。
  static const double _leftInset = 28;
  static const double _rightInset = 25;
  // 当前播放句不显示行时间和播放按钮，左右可以使用更宽的空间。
  static const double _currentLeftInset = 4;
  static const double _currentRightInset = 4;

  final ScrollController _scrollController = ScrollController();
  List<LyricsLine> _lines = const [];
  List<double> _lineHeights = const [];
  List<double> _lineOffsets = const [];
  double _viewportHeight = 0;
  double _panelWidth = 0;
  TextScaler _textScaler = TextScaler.noScaling;
  TextStyle _defaultTextStyle = const TextStyle();
  TextHeightBehavior? _textHeightBehavior;
  double _topPadding = 0;
  double _bottomPadding = 0;
  String _layoutSignature = '';
  int _currentIndex = -1;
  int _selectedIndex = -1;
  int _lastAutoScrollIndex = -2;
  bool _userScrolling = false;
  bool _indicatorVisible = false;
  bool _dragging = false;
  Timer? _returnTimer;

  @override
  void initState() {
    super.initState();
    _syncDocument();
  }

  @override
  void didUpdateWidget(covariant LyricsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final documentChanged = !identical(oldWidget.document, widget.document);
    final styleChanged =
        oldWidget.style.toJson().toString() != widget.style.toJson().toString();
    if (documentChanged) {
      _returnTimer?.cancel();
      _returnTimer = null;
      _userScrolling = false;
      _indicatorVisible = false;
      _dragging = false;
      _selectedIndex = -1;
      _lastAutoScrollIndex = -2;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      _syncDocument();
    } else if (styleChanged) {
      _resetLayout();
      _lastAutoScrollIndex = -2;
    }
  }

  void _syncDocument() {
    final doc = widget.document;
    _lines = doc == null ? const [] : doc.displayLines;
    _resetLayout();
  }

  void _resetLayout() {
    _lineHeights = const [];
    _lineOffsets = const [];
    _layoutSignature = '';
  }

  @override
  void dispose() {
    _returnTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  int _currentIndexFor(Duration position) {
    if (_lines.isEmpty) return -1;
    final timed = _lines.where((line) => line.isTimed).toList(growable: false);
    if (timed.isEmpty) return -1;
    final offset = widget.document?.offsetMs ?? 0;
    final ms = position.inMilliseconds;
    var lo = 0;
    var hi = timed.length - 1;
    var hit = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (timed[mid].startMs + offset <= ms) {
        hit = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    if (hit < 0) return -1;
    return _lines.indexOf(timed[hit]);
  }

  bool _hasUnitReading(LyricsLine line) {
    return line.units.any((unit) => unit.reading.trim().isNotEmpty);
  }

  List<String> _secondaryTextsFor(LyricsLine line) {
    final hasUnitReading = _hasUnitReading(line);
    return [
      if (line.reading.trim().isNotEmpty && !hasUnitReading)
        line.reading.trim(),
      if (line.translation.trim().isNotEmpty) line.translation.trim(),
    ];
  }

  String _displayTextFor(LyricsLine line) {
    if (line.type == 'credit') {
      final label = line.label.trim();
      return label.isEmpty ? line.text : '$label  ${line.text}';
    }
    return line.text;
  }

  double _measureUnitLayoutHeight(LyricsLine line, int index, double maxWidth) {
    final style = widget.style;
    final isCurrent = index == _currentIndex;
    final mainFontSize = style.mainFontSize * (isCurrent ? 1.18 : 1.0);
    final resolvedFontFamily = LyricsFontService.instance.resolveFamily(style);
    final mainFontFallback = LyricsFontService.instance.mainFontFallback(style);
    final mainStyle = TextStyle(
      fontFamily: resolvedFontFamily.isEmpty ? null : resolvedFontFamily,
      fontFamilyFallback: mainFontFallback,
      fontSize: mainFontSize,
      height: 1.18,
      fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
    );
    final mergedStyle = _defaultTextStyle.merge(mainStyle);
    final hasRuby = line.type != 'credit' && _hasUnitReading(line);
    final rubyHeight = hasRuby
        ? _textScaler.scale(style.secondaryFontSize) * 1.15
        : 0.0;
    final rubyGap = hasRuby ? style.secondarySpacing : 0.0;
    final widths = <double>[];
    var mainHeight = 0.0;

    void addUnit(String text) {
      if (text.isEmpty) return;
      final painter = TextPainter(
        text: TextSpan(text: text, style: mergedStyle),
        textDirection: TextDirection.ltr,
        textScaler: _textScaler,
        textHeightBehavior: _textHeightBehavior,
      )..layout();
      widths.add(painter.width);
      if (painter.height > mainHeight) {
        mainHeight = painter.height;
      }
    }

    if (line.pre.isNotEmpty) addUnit(line.pre);
    for (final unit in line.units) {
      addUnit('${unit.text}${unit.punct}');
    }
    if (widths.isEmpty) return 0;
    var rows = 1;
    var rowWidth = 0.0;
    for (final width in widths) {
      if (rowWidth > 0 && rowWidth + width > maxWidth + 0.01) {
        rows++;
        rowWidth = width;
      } else {
        rowWidth += width;
      }
    }
    return rows * (mainHeight + (hasRuby ? rubyHeight + rubyGap : 0));
  }

  double _measureLineHeight(LyricsLine line, int index) {
    final style = widget.style;
    final isCurrent = index == _currentIndex;
    final contentWidth = math.max(
      1.0,
      _panelWidth -
          (isCurrent
              ? _currentLeftInset + _currentRightInset
              : _leftInset + _rightInset),
    );
    final mainFontSize = style.mainFontSize * (isCurrent ? 1.18 : 1.0);
    final resolvedFontFamily = LyricsFontService.instance.resolveFamily(style);
    final mainFontFallback = LyricsFontService.instance.mainFontFallback(style);
    final mainStyle = TextStyle(
      fontFamily: resolvedFontFamily.isEmpty ? null : resolvedFontFamily,
      fontFamilyFallback: mainFontFallback,
      fontSize: mainFontSize,
      height: 1.18,
      fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
    );
    final unitMode =
        line.type != 'credit' &&
        line.units.isNotEmpty &&
        (isCurrent || _hasUnitReading(line));
    double height;
    if (unitMode) {
      height = _measureUnitLayoutHeight(line, index, contentWidth);
    } else {
      final painter = TextPainter(
        text: TextSpan(
          text: _displayTextFor(line),
          style: _defaultTextStyle.merge(mainStyle),
        ),
        textDirection: TextDirection.ltr,
        textScaler: _textScaler,
        textHeightBehavior: _textHeightBehavior,
        maxLines: line.type == 'credit' ? 2 : (isCurrent ? 3 : 2),
      )..layout(maxWidth: contentWidth);
      height = painter.height;
    }
    final secondaryHeight = _textScaler.scale(style.secondaryFontSize) * 1.15;
    for (final _ in _secondaryTextsFor(line)) {
      height += secondaryHeight + style.secondarySpacing;
    }
    height += style.lineSpacing;
    return math.max(1.0, height);
  }

  void _ensureLayout() {
    final signature =
        '${identityHashCode(widget.document)}|${_lines.length}|'
        '${widget.style.toJson()}|$_panelWidth|$_currentIndex|'
        '${_textScaler.scale(100).toStringAsFixed(4)}|'
        '${_defaultTextStyle.hashCode}|$_textHeightBehavior|'
        '${LyricsFontService.instance.resolveFamily(widget.style)}';
    if (signature != _layoutSignature || _lineHeights.length != _lines.length) {
      _layoutSignature = signature;
      final heights = List<double>.generate(_lines.length, (index) {
        return _measureLineHeight(_lines[index], index);
      });
      final offsets = List<double>.filled(_lines.length, 0);
      var offset = 0.0;
      for (var i = 0; i < heights.length; i++) {
        offsets[i] = offset;
        offset += heights[i];
      }
      _lineHeights = heights;
      _lineOffsets = offsets;
    }
    if (_lineHeights.isEmpty) {
      _topPadding = 0;
      _bottomPadding = 0;
      return;
    }
    _topPadding = math.max(
      0.0,
      _viewportHeight * 0.35 - _lineHeights.first / 2,
    );
    _bottomPadding = math.max(
      0.0,
      _viewportHeight * 0.35 - _lineHeights.last / 2,
    );
  }

  void _scheduleAutoScroll(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      if (index < 0 || index >= _lineOffsets.length) return;
      final max = _scrollController.position.maxScrollExtent;
      final center =
          _topPadding + _lineOffsets[index] + _lineHeights[index] / 2;
      final target = (center - _viewportHeight / 2).clamp(0.0, max).toDouble();
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _updateSelectedFromScroll() {
    if (_lines.isEmpty || _viewportHeight <= 0) return;
    if (_lineHeights.length != _lines.length) return;
    final contentCenter = _scrollController.offset + _viewportHeight / 2;
    final relative = contentCenter - _topPadding;
    var bestIndex = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < _lines.length; i++) {
      final center = _lineOffsets[i] + _lineHeights[i] / 2;
      final distance = (center - relative).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = i;
      }
    }
    bestIndex = bestIndex.clamp(0, _lines.length - 1);
    if (bestIndex != _selectedIndex) {
      setState(() => _selectedIndex = bestIndex);
    }
  }

  void _beginUserScroll() {
    _returnTimer?.cancel();
    _returnTimer = null;
    if (mounted) {
      setState(() {
        _userScrolling = true;
        _dragging = true;
        _indicatorVisible = true;
      });
    }
    _updateSelectedFromScroll();
  }

  void _endUserScroll() {
    _dragging = false;
    _updateSelectedFromScroll();
    _maybeStartReturnTimer();
  }

  void _maybeStartReturnTimer() {
    if (!_userScrolling || _dragging || _returnTimer != null) return;
    // 暂停时也要在 2 秒后收起选中框；但暂停状态不自动滚回当前句。
    if (!_indicatorVisible && !widget.isPlaying) return;
    _returnTimer = Timer(const Duration(seconds: 2), () {
      _returnTimer = null;
      if (!mounted) return;
      final playing = widget.isPlaying;
      setState(() {
        _indicatorVisible = false;
        _selectedIndex = -1;
        _dragging = false;
        if (playing) {
          _userScrolling = false;
        }
      });
      if (playing) {
        _lastAutoScrollIndex = -2;
      }
    });
  }

  Future<void> _playSelectedLine() async {
    final index = _selectedIndex;
    if (index < 0 || index >= _lines.length) return;
    final line = _lines[index];
    if (!line.isTimed) return;
    _returnTimer?.cancel();
    _returnTimer = null;
    final wasPlaying = widget.isPlaying;
    final offset = widget.document?.offsetMs ?? 0;
    setState(() {
      _userScrolling = false;
      _indicatorVisible = false;
      _selectedIndex = -1;
      _dragging = false;
      _lastAutoScrollIndex = -2;
    });
    await widget.onSeek(Duration(milliseconds: line.startMs + offset));
    if (!wasPlaying) {
      await widget.onPlay();
    }
    if (!mounted) return;
    _lastAutoScrollIndex = -2;
  }

  WrapAlignment _wrapAlignmentFor(TextAlign align) {
    switch (align) {
      case TextAlign.left:
      case TextAlign.start:
        return WrapAlignment.start;
      case TextAlign.right:
      case TextAlign.end:
        return WrapAlignment.end;
      case TextAlign.center:
      case TextAlign.justify:
        return WrapAlignment.center;
    }
  }

  double _blurSigmaFor(int index, int currentIndex) {
    final blur = widget.style.blur * 0.35;
    if (blur <= 0 || index == currentIndex) return 0;
    if (currentIndex < 0) return blur * 0.45;
    final distance = (index - currentIndex).abs();
    final factor = (0.25 + 0.25 * distance).clamp(0.25, 1.0);
    return blur * factor;
  }

  String _formatTime(int ms) {
    final value = ms < 0 ? 0 : ms;
    final minutes = value ~/ 60000;
    final seconds = (value % 60000) ~/ 1000;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildRubyUnit({
    required Widget main,
    required String ruby,
    required bool hasRuby,
    required double rubyHeight,
    required double rubyGap,
    required TextStyle rubyStyle,
  }) {
    if (!hasRuby) return main;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.only(top: rubyHeight + rubyGap),
          child: main,
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: rubyHeight,
          child: ruby.isEmpty
              ? const SizedBox.shrink()
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Text(
                    ruby,
                    maxLines: 1,
                    softWrap: false,
                    style: rubyStyle,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildLine(int index, int currentIndex, Color currentColor) {
    final line = _lines[index];
    final style = widget.style;
    final isCurrent = index == currentIndex;
    final isSelected = _indicatorVisible && index == _selectedIndex;
    final surface = Theme.of(context).colorScheme.onSurface;
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    final customMain = style.mainColorValue == null
        ? null
        : Color(style.mainColorValue!);
    final customSecondary = style.secondaryColorValue == null
        ? null
        : Color(style.secondaryColorValue!);
    final mainFontSize = style.mainFontSize * (isCurrent ? 1.18 : 1.0);
    final resolvedFontFamily = LyricsFontService.instance.resolveFamily(style);
    final resolvedSecondaryFontFamily = LyricsFontService.instance
        .resolveSecondaryFamily(style);
    final baseStyle = TextStyle(
      fontFamily: resolvedFontFamily.isEmpty ? null : resolvedFontFamily,
      fontFamilyFallback: LyricsFontService.instance.mainFontFallback(style),
      fontSize: mainFontSize,
      height: 1.18,
      fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
    );
    final normalMainColor = (customMain ?? surface).withValues(alpha: 0.74);
    final normalMainStyle = baseStyle.copyWith(color: normalMainColor);

    Widget mainText;
    if (line.type == 'credit') {
      mainText = Text(
        _displayTextFor(line),
        textAlign: style.align,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: baseStyle.copyWith(
          color: isCurrent ? (customMain ?? currentColor) : normalMainColor,
        ),
      );
    } else if (line.units.isNotEmpty && (isCurrent || _hasUnitReading(line))) {
      final localMs =
          widget.position.inMilliseconds -
          (line.startMs + (widget.document?.offsetMs ?? 0));
      final highlightColor = customMain ?? currentColor;
      final futureColor = (customMain ?? surface).withValues(alpha: 0.38);
      final futureStyle = baseStyle.copyWith(color: futureColor);
      final highlightStyle = baseStyle.copyWith(color: highlightColor);
      final hasRuby = _hasUnitReading(line);
      final rubyHeight = hasRuby
          ? _textScaler.scale(style.secondaryFontSize) * 1.15
          : 0.0;
      final rubyGap = hasRuby ? style.secondarySpacing : 0.0;
      final rubyBase =
          customSecondary ?? (isCurrent ? currentColor : secondary);
      final rubyStyle = TextStyle(
        fontFamily: resolvedSecondaryFontFamily.isEmpty
            ? null
            : resolvedSecondaryFontFamily,
        fontSize: style.secondaryFontSize,
        height: 1.0,
        color: rubyBase.withValues(alpha: isCurrent ? 0.82 : 0.65),
      );

      final children = <Widget>[];
      if (line.pre.isNotEmpty) {
        children.add(
          _buildRubyUnit(
            main: Text(line.pre, style: futureStyle),
            ruby: '',
            hasRuby: hasRuby,
            rubyHeight: rubyHeight,
            rubyGap: rubyGap,
            rubyStyle: rubyStyle,
          ),
        );
      }
      for (var i = 0; i < line.units.length; i++) {
        final unit = line.units[i];
        var unitDuration = unit.durationMs;
        if (unitDuration <= 0) {
          if (i + 1 < line.units.length) {
            unitDuration = line.units[i + 1].offsetMs - unit.offsetMs;
          } else if (line.durationMs > unit.offsetMs) {
            unitDuration = line.durationMs - unit.offsetMs;
          }
        }
        if (unitDuration <= 0) unitDuration = 1;
        final end = unit.offsetMs + unitDuration;
        final double progress;
        if (!isCurrent) {
          progress = 0;
        } else if (localMs <= unit.offsetMs) {
          progress = 0;
        } else if (localMs >= end) {
          progress = 1;
        } else {
          progress = ((localMs - unit.offsetMs) / unitDuration).clamp(0.0, 1.0);
        }
        final text = '${unit.text}${unit.punct}';
        final Widget unitMain = isCurrent
            ? _KaraokeUnit(
                text: text,
                baseStyle: futureStyle,
                highlightStyle: highlightStyle,
                progress: progress,
                motion: style.motion,
              )
            : Text(text, style: normalMainStyle);
        children.add(
          _buildRubyUnit(
            main: unitMain,
            ruby: unit.reading.trim(),
            hasRuby: hasRuby,
            rubyHeight: rubyHeight,
            rubyGap: rubyGap,
            rubyStyle: rubyStyle,
          ),
        );
      }
      mainText = SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: _wrapAlignmentFor(style.align),
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        ),
      );
    } else {
      mainText = Text(
        line.text,
        textAlign: style.align,
        maxLines: isCurrent ? 3 : 2,
        overflow: TextOverflow.ellipsis,
        style: baseStyle.copyWith(
          color: isCurrent ? (customMain ?? currentColor) : normalMainColor,
        ),
      );
    }

    final secondaryLines = _secondaryTextsFor(line);
    final secondaryColor = customSecondary ?? secondary;

    Widget content = Center(
      child: Padding(
        padding: EdgeInsets.only(
          left: isCurrent ? _currentLeftInset : _leftInset,
          right: isCurrent ? _currentRightInset : _rightInset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            mainText,
            for (final text in secondaryLines) ...[
              SizedBox(height: style.secondarySpacing),
              Text(
                text,
                textAlign: style.align,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: resolvedSecondaryFontFamily.isEmpty
                      ? null
                      : resolvedSecondaryFontFamily,
                  fontSize: style.secondaryFontSize,
                  height: 1.15,
                  color: isCurrent
                      ? secondaryColor.withValues(alpha: 0.86)
                      : secondaryColor.withValues(alpha: 0.72),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final blur = isSelected ? 0.0 : _blurSigmaFor(index, currentIndex);
    if (blur > 0.05) {
      content = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: content,
      );
    }

    return SizedBox(height: _lineHeights[index], child: content);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            widget.error!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 13,
            ),
          ),
        ),
      );
    }
    if (widget.document == null || _lines.isEmpty) {
      return Center(
        child: Text(
          '未设置歌词\n点击上方歌词图标导入',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      );
    }

    _currentIndex = _currentIndexFor(widget.position);
    _maybeStartReturnTimer();

    final currentColor =
        widget.highlightColor ?? Theme.of(context).colorScheme.primary;
    final outline = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.45);

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportHeight = constraints.maxHeight;
        _textScaler = MediaQuery.textScalerOf(context);
        final defaultTextStyle = DefaultTextStyle.of(context);
        _defaultTextStyle = defaultTextStyle.style;
        _textHeightBehavior = defaultTextStyle.textHeightBehavior;
        _panelWidth = constraints.maxWidth;
        _ensureLayout();

        final autoTarget = _currentIndex >= 0
            ? _currentIndex
            : (widget.document?.hasTimedLines == true ? 0 : -1);
        if (!_userScrolling &&
            autoTarget >= 0 &&
            _lastAutoScrollIndex != _currentIndex) {
          _lastAutoScrollIndex = _currentIndex;
          _scheduleAutoScroll(autoTarget);
        }

        final selectedLine =
            _selectedIndex >= 0 && _selectedIndex < _lines.length
            ? _lines[_selectedIndex]
            : null;
        final selectedTimed = selectedLine?.isTimed ?? false;
        final selectedOffset = widget.document?.offsetMs ?? 0;
        final selectedHeight = selectedLine == null
            ? 0.0
            : _lineHeights[_selectedIndex];
        var selectedCenter = _viewportHeight / 2;
        if (_selectedIndex >= 0 &&
            _selectedIndex < _lineOffsets.length &&
            _scrollController.hasClients) {
          selectedCenter =
              _topPadding +
              _lineOffsets[_selectedIndex] +
              selectedHeight / 2 -
              _scrollController.offset;
        }

        return Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification &&
                    notification.dragDetails != null) {
                  _beginUserScroll();
                } else if (notification is ScrollUpdateNotification &&
                    _userScrolling) {
                  _updateSelectedFromScroll();
                } else if (notification is ScrollEndNotification &&
                    _userScrolling) {
                  _endUserScroll();
                }
                return false;
              },
              child: ListView.builder(
                controller: _scrollController,
                padding: EdgeInsets.only(
                  top: _topPadding,
                  bottom: _bottomPadding,
                ),
                itemExtentBuilder: (index, _) => _lineHeights[index],
                physics: const ClampingScrollPhysics(),
                itemCount: _lines.length,
                itemBuilder: (context, index) =>
                    _buildLine(index, _currentIndex, currentColor),
              ),
            ),
            if (_indicatorVisible && selectedLine != null) ...[
              Positioned(
                left: 0,
                right: 0,
                top: selectedCenter - selectedHeight / 2,
                height: selectedHeight,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              if (selectedTimed)
                Positioned(
                  left: 12,
                  top: selectedCenter - 9,
                  child: IgnorePointer(
                    child: Text(
                      _formatTime(selectedLine.startMs + selectedOffset),
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),
              if (selectedTimed)
                Positioned(
                  right: 8,
                  top: selectedCenter - 17,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _playSelectedLine,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: outline, width: 1.2),
                        ),
                        child: Icon(
                          Icons.play_arrow,
                          size: 21,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _KaraokeUnit extends StatelessWidget {
  const _KaraokeUnit({
    required this.text,
    required this.baseStyle,
    required this.highlightStyle,
    required this.progress,
    required this.motion,
  });

  final String text;
  final TextStyle baseStyle;
  final TextStyle highlightStyle;
  final double progress;
  final LyricsMotion motion;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (progress <= 0) {
      child = Text(text, style: baseStyle);
    } else if (progress >= 1) {
      child = Text(text, style: highlightStyle);
    } else {
      child = Stack(
        children: [
          Text(text, style: baseStyle),
          ClipRect(
            clipper: _ProgressClipper(progress),
            child: Text(text, style: highlightStyle),
          ),
        ],
      );
    }
    if (motion == LyricsMotion.charGrow && progress > 0 && progress < 1) {
      final scale = 1 + 0.14 * math.sin(math.pi * progress);
      return Transform.scale(scale: scale, child: child);
    }
    return child;
  }
}

class _ProgressClipper extends CustomClipper<Rect> {
  const _ProgressClipper(this.progress);

  final double progress;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * progress, size.height);

  @override
  bool shouldReclip(covariant _ProgressClipper oldClipper) =>
      oldClipper.progress != progress;
}
