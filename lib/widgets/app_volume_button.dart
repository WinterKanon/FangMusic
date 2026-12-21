import 'package:flutter/material.dart';

import '../services/volume_hud_controller.dart';

/// App 音量快捷按钮（v1.3.0：打开/关闭全局双音量 HUD）
class AppVolumeButton extends StatelessWidget {
  const AppVolumeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: '音量',
      icon: const Icon(Icons.volume_up),
      onPressed: VolumeHudController.instance.toggleForIcon,
    );
  }
}
