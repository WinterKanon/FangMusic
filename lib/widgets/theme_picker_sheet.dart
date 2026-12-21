import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_icon_colors.dart';
import '../pages/settings_page.dart';
import '../providers/theme_provider.dart';
import 'preset_color_picker.dart';

/// 公共主题选择弹窗（主页/收藏页/歌单页共用，v1.2.2）
Future<void> showThemePickerSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final theme = ctx.watch<ThemeProvider>();
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.82,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    '主题',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode),
                        label: Text('日间'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode),
                        label: Text('夜间'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto),
                        label: Text('跟随系统'),
                      ),
                    ],
                    selected: {theme.themeMode},
                    onSelectionChanged: (s) => theme.setThemeMode(s.first),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: PresetColorPicker(
                    selected: theme.presetSeed,
                    defaultSelected: theme.isDefaultPreset,
                    onSelect: (c) => theme.setPresetSeed(c),
                  ),
                ),
                ListTile(
                  leading: Icon(
                    Icons.tune,
                    color: AppIconColors.of(ctx).settings,
                  ),
                  title: const Text('更多主题设置…'),
                  subtitle: const Text('自定义颜色、背景图片与遮罩浓度'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SettingsPage(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      );
    },
  );
}
