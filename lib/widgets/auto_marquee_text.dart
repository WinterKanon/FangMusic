import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';

/// 单行文本：未溢出时普通显示，溢出时延迟后滚动（v1.3.0 优化）
class AutoMarqueeText extends StatelessWidget {
  const AutoMarqueeText(
    this.text, {
    super.key,
    this.style,
    this.wait = const Duration(seconds: 2),
  });

  final String text;
  final TextStyle? style;
  final Duration wait;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: effectiveStyle),
          maxLines: 1,
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        if (painter.width <= constraints.maxWidth) {
          return Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: effectiveStyle,
          );
        }
        final fontSize = effectiveStyle.fontSize ?? 14;
        return SizedBox(
          height: fontSize * 1.35,
          child: Marquee(
            text: text,
            style: effectiveStyle,
            scrollAxis: Axis.horizontal,
            blankSpace: 40,
            velocity: 30,
            startAfter: wait,
            pauseAfterRound: wait,
            startPadding: 0,
          ),
        );
      },
    );
  }
}
