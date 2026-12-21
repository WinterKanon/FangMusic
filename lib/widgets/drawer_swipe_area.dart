import 'package:flutter/material.dart';

/// 左侧安全区右滑打开抽屉（v1.2.2）
///
/// 从屏幕左边缘内缩 24dp 开始，避开系统全面屏返回手势；
/// 只覆盖页面主体，不含底部播放栏，因此不会与进度条拖动冲突。
class DrawerSwipeArea extends StatelessWidget {
  const DrawerSwipeArea({
    super.key,
    required this.scaffoldKey,
    this.fraction = 0.75,
  });

  final GlobalKey<ScaffoldState> scaffoldKey;

  /// 从左侧安全区起点到屏幕宽度的比例（v1.2.2：0.75）
  final double fraction;

  @override
  Widget build(BuildContext context) {
    const leftInset = 24.0;
    final width =
        (MediaQuery.sizeOf(context).width * fraction - leftInset)
            .clamp(40.0, double.infinity);
    return Positioned(
      left: leftInset,
      top: 0,
      bottom: 0,
      width: width,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (details) {
          final v = details.primaryVelocity ?? 0;
          if (v > 180) {
            scaffoldKey.currentState?.openDrawer();
          }
        },
      ),
    );
  }
}
