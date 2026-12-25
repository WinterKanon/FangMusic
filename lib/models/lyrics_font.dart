/// 歌词字体来源。
enum LyricsFontSource { system, bundled, online }

/// 歌词字体候选项。
class LyricsFontOption {
  const LyricsFontOption({
    required this.label,
    required this.family,
    required this.source,
  });

  final String label;

  /// system：系统字体别名；
  /// bundled：pubspec 中声明的内置字体 family；
  /// online：Google Fonts 的字体名。
  final String family;
  final LyricsFontSource source;

  static const sampleText = 'Aa 风花';
}

/// 系统自带字体（不增加安装包体积）。
const List<LyricsFontOption> lyricsSystemFonts = [
  LyricsFontOption(label: '默认', family: '', source: LyricsFontSource.system),
  LyricsFontOption(
    label: '黑体',
    family: 'sans-serif',
    source: LyricsFontSource.system,
  ),
  LyricsFontOption(
    label: '宋体',
    family: 'serif',
    source: LyricsFontSource.system,
  ),
  LyricsFontOption(
    label: '等宽',
    family: 'monospace',
    source: LyricsFontSource.system,
  ),
  LyricsFontOption(
    label: '窄体',
    family: 'sans-serif-condensed',
    source: LyricsFontSource.system,
  ),
  LyricsFontOption(
    label: '细体',
    family: 'sans-serif-light',
    source: LyricsFontSource.system,
  ),
  LyricsFontOption(
    label: '中粗',
    family: 'sans-serif-medium',
    source: LyricsFontSource.system,
  ),
];

/// 内置 OFL 字体（打包在安装包内，离线可用）。
///
/// 当前 3 个字体合计约 12.5MB，低于 30MB 的内置上限。
const List<LyricsFontOption> lyricsBundledFonts = [
  LyricsFontOption(
    label: '马善政毛笔',
    family: 'MaShanZheng',
    source: LyricsFontSource.bundled,
  ),
  LyricsFontOption(
    label: '龙藏体',
    family: 'LongCang',
    source: LyricsFontSource.bundled,
  ),
  LyricsFontOption(
    label: '站酷快乐',
    family: 'ZCOOLKuaiLe',
    source: LyricsFontSource.bundled,
  ),
];

/// 在线字体（Google Fonts，首次使用联网下载并缓存）。
const List<LyricsFontOption> lyricsOnlineFonts = [
  LyricsFontOption(
    label: '思源黑体',
    family: 'Noto Sans SC',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: '思源宋体',
    family: 'Noto Serif SC',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: '思源黑体 TC',
    family: 'Noto Sans TC',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: '思源宋体 TC',
    family: 'Noto Serif TC',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: '思源黑体 HK',
    family: 'Noto Sans HK',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: '思源宋体 HK',
    family: 'Noto Serif HK',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: '站酷小薇',
    family: 'ZCOOL XiaoWei',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: '站酷庆科黄油',
    family: 'ZCOOL QingKe HuangYou',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: '志莽行书',
    family: 'Zhi Mang Xing',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: '刘建毛草',
    family: 'Liu Jian Mao Cao',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Roboto',
    family: 'Roboto',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Open Sans',
    family: 'Open Sans',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Lato',
    family: 'Lato',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Montserrat',
    family: 'Montserrat',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Poppins',
    family: 'Poppins',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Inter',
    family: 'Inter',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Raleway',
    family: 'Raleway',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Nunito',
    family: 'Nunito',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Oswald',
    family: 'Oswald',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Merriweather',
    family: 'Merriweather',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Playfair Display',
    family: 'Playfair Display',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Roboto Slab',
    family: 'Roboto Slab',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Bebas Neue',
    family: 'Bebas Neue',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Pacifico',
    family: 'Pacifico',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Lobster',
    family: 'Lobster',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Dancing Script',
    family: 'Dancing Script',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Great Vibes',
    family: 'Great Vibes',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Cinzel',
    family: 'Cinzel',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Cormorant Garamond',
    family: 'Cormorant Garamond',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'EB Garamond',
    family: 'EB Garamond',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Libre Baskerville',
    family: 'Libre Baskerville',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Source Sans 3',
    family: 'Source Sans 3',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Work Sans',
    family: 'Work Sans',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'DM Sans',
    family: 'DM Sans',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Manrope',
    family: 'Manrope',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Sora',
    family: 'Sora',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Outfit',
    family: 'Outfit',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Plus Jakarta Sans',
    family: 'Plus Jakarta Sans',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Figtree',
    family: 'Figtree',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Rubik',
    family: 'Rubik',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Karla',
    family: 'Karla',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Mulish',
    family: 'Mulish',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Barlow',
    family: 'Barlow',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Barlow Condensed',
    family: 'Barlow Condensed',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Jost',
    family: 'Jost',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Josefin Sans',
    family: 'Josefin Sans',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Quicksand',
    family: 'Quicksand',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Comfortaa',
    family: 'Comfortaa',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Ubuntu',
    family: 'Ubuntu',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Fira Sans',
    family: 'Fira Sans',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Fira Code',
    family: 'Fira Code',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'JetBrains Mono',
    family: 'JetBrains Mono',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Source Code Pro',
    family: 'Source Code Pro',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'IBM Plex Sans',
    family: 'IBM Plex Sans',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'IBM Plex Serif',
    family: 'IBM Plex Serif',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'IBM Plex Mono',
    family: 'IBM Plex Mono',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Noto Sans',
    family: 'Noto Sans',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Noto Serif',
    family: 'Noto Serif',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Noto Sans Mono',
    family: 'Noto Sans Mono',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Satisfy',
    family: 'Satisfy',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Caveat',
    family: 'Caveat',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Kalam',
    family: 'Kalam',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Indie Flower',
    family: 'Indie Flower',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Shadows Into Light',
    family: 'Shadows Into Light',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Permanent Marker',
    family: 'Permanent Marker',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Amatic SC',
    family: 'Amatic SC',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Patrick Hand',
    family: 'Patrick Hand',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Sacramento',
    family: 'Sacramento',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Parisienne',
    family: 'Parisienne',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Allura',
    family: 'Allura',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Alex Brush',
    family: 'Alex Brush',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Tangerine',
    family: 'Tangerine',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Cookie',
    family: 'Cookie',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Lora',
    family: 'Lora',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Crimson Text',
    family: 'Crimson Text',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Crimson Pro',
    family: 'Crimson Pro',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Bitter',
    family: 'Bitter',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Arvo',
    family: 'Arvo',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Rokkitt',
    family: 'Rokkitt',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Zilla Slab',
    family: 'Zilla Slab',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Spectral',
    family: 'Spectral',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Newsreader',
    family: 'Newsreader',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Frank Ruhl Libre',
    family: 'Frank Ruhl Libre',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Anton',
    family: 'Anton',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Archivo Black',
    family: 'Archivo Black',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Alfa Slab One',
    family: 'Alfa Slab One',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Righteous',
    family: 'Righteous',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Bungee',
    family: 'Bungee',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Teko',
    family: 'Teko',
    source: LyricsFontSource.online,
  ),
  LyricsFontOption(
    label: 'Staatliches',
    family: 'Staatliches',
    source: LyricsFontSource.online,
  ),
];

/// 实际展示的在线字体（总数上限 100）。
List<LyricsFontOption> get lyricsVisibleOnlineFonts {
  final limit = 100 - lyricsSystemFonts.length - lyricsBundledFonts.length;
  return lyricsOnlineFonts
      .take(limit.clamp(0, lyricsOnlineFonts.length))
      .toList();
}

/// 全部候选项；在线字体最多补足到总计 100 种。
List<LyricsFontOption> get allLyricsFonts => [
  ...lyricsSystemFonts,
  ...lyricsBundledFonts,
  ...lyricsVisibleOnlineFonts,
];
