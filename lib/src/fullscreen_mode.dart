/// Aspect ratio threshold below which screens are treated as nearly square.
const double kScreenRatio = 1.2;

/// Legacy fullscreen orientation mode presets.
enum FullScreenMode {
  /// Automatically matches the video orientation (default).
  auto('按视频方向（默认）'),

  /// Keeps the current orientation unchanged.
  none('不改变当前方向'),

  /// Forces portrait orientation.
  vertical('强制竖屏'),

  /// Forces landscape orientation.
  horizontal('强制横屏'),

  /// Uses portrait for portrait videos or screens with aspect ratio below [kScreenRatio], otherwise landscape.
  ratio('屏幕长宽比<$kScreenRatio或为竖屏视频时竖屏，否则横屏'),

  /// Follows gravity rotation regardless of system rotation lock (Android only).
  gravity('忽略系统方向锁定，强制按重力转屏（仅安卓）');

  /// Human-readable description of this mode.
  final String desc;

  /// Creates a [FullScreenMode] with its display description [desc].
  const FullScreenMode(this.desc);
}
