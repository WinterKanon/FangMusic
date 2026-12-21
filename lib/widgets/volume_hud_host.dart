import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../services/volume_hud_controller.dart';
import '../services/volume_key_service.dart';

/// 全局双音量 HUD（v1.3.0）
///
/// 包裹在 MaterialApp.builder 中，覆盖所有页面但不使用模态遮罩：
/// 只有音量条本身接收触摸，其它区域操作不受影响。
class VolumeHudHost extends StatefulWidget {
  const VolumeHudHost({super.key, required this.child});

  final Widget child;

  @override
  State<VolumeHudHost> createState() => _VolumeHudHostState();
}

class _VolumeHudHostState extends State<VolumeHudHost> {
  final GlobalKey _hudKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        VolumeHudController.instance,
        VolumeKeyService.instance,
      ]),
      builder: (context, _) {
        final controller = VolumeHudController.instance;
        final visible = controller.visible;
        final colors = Theme.of(context).colorScheme;
        final media = MediaQuery.of(context);
        final theme = context.watch<ThemeProvider>();
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = theme.volumeHudColor(isDark);
        final appBarBottom = media.padding.top + kToolbarHeight;
        //顶部 = AppBar(含48dp信息栏)与 body 交界再向下 10dp；
        //底部 = 底部播放栏108 + 定位按钮bottom140 + 按钮42 + 10。
        final hudTop = appBarBottom + 48 + 10;
        final hudBottom = 108.0 + 140 + 42 + 10;

        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (event) {
            if (!visible || controller.source != VolumeHudSource.icon) return;
            final box = _hudKey.currentContext?.findRenderObject();
            if (box is RenderBox && box.hasSize) {
              final local = box.globalToLocal(event.position);
              if ((Offset.zero & box.size).contains(local)) return;
            }
            // AppBar 内的音符按钮/其它按钮保持可点，避免“点音符关闭”被抢跑。
            if (event.position.dy < appBarBottom) return;
            controller.hide();
          },
          child: Stack(
            children: [
              Positioned.fill(child: widget.child),
              if (visible)
                Positioned(
                  right: 12,
                  top: hudTop,
                  bottom: hudBottom,
                  child: KeyedSubtree(
                    key: _hudKey,
                    child: _VolumeHudPanel(
                      systemPercent: controller.systemPercent,
                      appPercent: controller.appPercent,
                      colors: colors,
                      accent: accent,
                      onSystemChanged: controller.setSystemPercent,
                      onAppChanged: (v) =>
                          VolumeKeyService.instance.setVolume(v / 100),
                      onInteraction: controller.touch,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _VolumeHudPanel extends StatelessWidget {
  const _VolumeHudPanel({
    required this.systemPercent,
    required this.appPercent,
    required this.colors,
    required this.accent,
    required this.onSystemChanged,
    required this.onAppChanged,
    required this.onInteraction,
  });

  final double? systemPercent;
  final double appPercent;
  final ColorScheme colors;
  final Color accent;
  final ValueChanged<double> onSystemChanged;
  final ValueChanged<double> onAppChanged;
  final VoidCallback onInteraction;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      color: colors.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _VolumeColumn(
              label: '系统',
              percent: systemPercent,
              colors: colors,
              accent: accent,
              enabled: systemPercent != null,
              onChanged: onSystemChanged,
              onInteraction: onInteraction,
            ),
            const SizedBox(width: 8),
            _VolumeColumn(
              label: '应用',
              percent: appPercent,
              colors: colors,
              accent: accent,
              enabled: true,
              onChanged: onAppChanged,
              onInteraction: onInteraction,
            ),
          ],
        ),
      ),
    );
  }
}

class _VolumeColumn extends StatelessWidget {
  const _VolumeColumn({
    required this.label,
    required this.percent,
    required this.colors,
    required this.accent,
    required this.enabled,
    required this.onChanged,
    required this.onInteraction,
  });

  final String label;
  final double? percent;
  final ColorScheme colors;
  final Color accent;
  final bool enabled;
  final ValueChanged<double> onChanged;
  final VoidCallback onInteraction;

  @override
  Widget build(BuildContext context) {
    final value = percent ?? 0;
    return SizedBox(
      width: 38,
      child: Column(
        children: [
          Expanded(
            child: _VerticalVolumeBar(
              value: value,
              enabled: enabled,
              colors: colors,
              accent: accent,
              onChanged: onChanged,
              onInteraction: onInteraction,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: accent.withValues(alpha: 0.85),
            ),
          ),
          Text(
            percent == null ? '--' : '${percent!.round()}%',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalVolumeBar extends StatefulWidget {
  const _VerticalVolumeBar({
    required this.value,
    required this.enabled,
    required this.colors,
    required this.accent,
    required this.onChanged,
    required this.onInteraction,
  });

  final double value;
  final bool enabled;
  final ColorScheme colors;
  final Color accent;
  final ValueChanged<double> onChanged;
  final VoidCallback onInteraction;

  @override
  State<_VerticalVolumeBar> createState() => _VerticalVolumeBarState();
}

class _VerticalVolumeBarState extends State<_VerticalVolumeBar> {
  double? _dragValue;

  void _setFromPosition(Offset local, double height) {
    if (!widget.enabled || height <= 0) return;
    final value = ((1 - local.dy / height) * 100).clamp(0.0, 100.0);
    setState(() => _dragValue = value);
    widget.onChanged(value);
    widget.onInteraction();
  }

  @override
  Widget build(BuildContext context) {
    final value = _dragValue ?? widget.value;
    final colors = widget.colors;
    final activeColor =
        widget.enabled ? widget.accent : colors.outlineVariant;
    final inactiveColor =
        Color.lerp(widget.accent, Colors.grey, 0.55)!.withValues(alpha: 0.42);
    return Semantics(
      label: widget.enabled ? '音量' : '系统音量不可用',
      value: '${value.round()}%',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _setFromPosition(d.localPosition, height),
            onPanDown: (d) => _setFromPosition(d.localPosition, height),
            onPanUpdate: (d) => _setFromPosition(d.localPosition, height),
            onPanEnd: (_) => setState(() => _dragValue = null),
            onTapUp: (_) => setState(() => _dragValue = null),
            child: Center(
              child: SizedBox(
                width: 30,
                height: height,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    //整根轨道：当前音量以上的部分稍暗稍灰
                    Container(
                      width: 6,
                      height: height,
                      decoration: BoxDecoration(
                        color: inactiveColor,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    //当前音量以下：主题色正常显示
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: (value / 100).clamp(0.0, 1.0),
                        child: Container(
                          width: 6,
                          decoration: BoxDecoration(
                            color: activeColor,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                    //环形小圆：穿在线上
                    Align(
                      alignment: Alignment(0, 1 - 2 * (value / 100)),
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.surface,
                          border: Border.all(color: activeColor, width: 3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
