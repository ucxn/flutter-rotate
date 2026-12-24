/// Top-level configuration complexity mode for orientation policies.
enum OrientationPolicyMode {
  /// 简单配置 (`simple`).
  simple('简单配置'),

  /// 高级配置 (`advanced`).
  advanced('高级配置'),

  /// 哥哥科技模式 (`brotherTech`).
  brotherTech('哥哥科技模式');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [OrientationPolicyMode] option with display description [desc].
  const OrientationPolicyMode(this.desc);
}

/// Initial orientation requested when the app starts.
enum AppInitialOrientation {
  /// 跟随系统当前方向 (`system`).
  system('跟随系统当前方向'),

  /// 竖屏 (`portrait`).
  portrait('竖屏'),

  /// 横屏 (`landscape`).
  landscape('横屏'),

  /// 正竖屏 (`portraitUp`).
  portraitUp('正竖屏'),

  /// 倒竖屏 (`portraitDown`).
  portraitDown('倒竖屏'),

  /// 左横屏 (`landscapeLeft`).
  landscapeLeft('左横屏'),

  /// 右横屏 (`landscapeRight`).
  landscapeRight('右横屏');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [AppInitialOrientation] option with display description [desc].
  const AppInitialOrientation(this.desc);
}

/// Runtime rotation behavior on regular app pages.
enum AppRotationMode {
  /// 保持初始方向 (`lockInitial`).
  lockInitial('保持初始方向'),

  /// 遵循系统旋转设置 (`followSystem`).
  followSystem('遵循系统旋转设置'),

  /// 始终自动旋转（忽略旋转锁定） (`alwaysAuto`).
  alwaysAuto('始终自动旋转（忽略旋转锁定）');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [AppRotationMode] option with display description [desc].
  const AppRotationMode(this.desc);
}

/// Runtime rotation behavior on inline (non-fullscreen) video pages.
enum WindowedPlayerRotationMode {
  /// 沿用 APP 普通页面的设置 (`inheritApp`).
  inheritApp('沿用 APP 普通页面的设置'),

  /// 保持进入视频页时的方向 (`keepCurrent`).
  keepCurrent('保持进入视频页时的方向'),

  /// 遵循系统旋转设置 (`followSystem`).
  followSystem('遵循系统旋转设置'),

  /// 始终自动旋转（忽略旋转锁定） (`alwaysAuto`).
  alwaysAuto('始终自动旋转（忽略旋转锁定）');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [WindowedPlayerRotationMode] option with display description [desc].
  const WindowedPlayerRotationMode(this.desc);
}

/// Orientation signal source used during fullscreen playback.
enum FullScreenRotationSource {
  /// 保持当前方向 (`keepCurrent`).
  keepCurrent('保持当前方向'),

  /// 遵循系统旋转设置 (`followSystem`).
  followSystem('遵循系统旋转设置'),

  /// 始终自动旋转（忽略旋转锁定） (`alwaysAuto`).
  alwaysAuto('始终自动旋转（忽略旋转锁定）'),

  /// APP 重力传感器 (`appGravity`).
  appGravity('APP 重力传感器'),

  /// 跟随视频页 (`followWindowed`).
  followWindowed('跟随视频页');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [FullScreenRotationSource] option with display description [desc].
  const FullScreenRotationSource(this.desc);
}

/// Allowed orientation scope during fullscreen playback.
enum FullScreenAllowedOrientation {
  /// 全部 (`all`).
  all('全部'),

  /// 仅横屏 (`landscape`).
  landscape('仅横屏'),

  /// 仅竖屏 (`portrait`).
  portrait('仅竖屏'),

  /// 只允许和进入时同为横屏或竖屏 (`entryAxis`).
  entryAxis('进入后只允许同轴旋转'),

  /// 只允许进入时那一个方向 (`entryExact`).
  entryExact('只允许进入时具体方向');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [FullScreenAllowedOrientation] option with display description [desc].
  const FullScreenAllowedOrientation(this.desc);
}

/// Automatic fullscreen enter/exit trigger behavior.
enum OrientationFullscreenTrigger {
  /// 关闭 (`off`).
  off('关闭'),

  /// 横置进入 (`landscapeEnter`).
  landscapeEnter('横置进入'),

  /// 竖置退出 (`portraitExit`).
  portraitExit('竖置退出'),

  /// 横置进入并竖置退出 (`both`).
  both('横置进入并竖置退出');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [OrientationFullscreenTrigger] option with display description [desc].
  const OrientationFullscreenTrigger(this.desc);
}

/// Signal source used to detect fullscreen orientation triggers.
enum OrientationTriggerSource {
  /// 系统界面方向 (`system`).
  system('系统界面方向'),

  /// APP 重力传感器 (`appGravity`).
  appGravity('APP 重力传感器'),

  /// 两者任一满足 (`any`).
  any('两者任一满足'),

  /// 两者同时满足 (`both`).
  both('两者同时满足');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [OrientationTriggerSource] option with display description [desc].
  const OrientationTriggerSource(this.desc);
}

/// Video aspect-ratio filter for orientation-based fullscreen triggers.
enum OrientationTriggerContent {
  /// 所有视频 (`all`).
  all('所有视频'),

  /// 仅横屏视频 (`landscapeVideo`).
  landscapeVideo('仅横屏视频'),

  /// 仅竖屏视频 (`portraitVideo`).
  portraitVideo('仅竖屏视频');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [OrientationTriggerContent] option with display description [desc].
  const OrientationTriggerContent(this.desc);
}

/// Target orientation applied when entering fullscreen.
enum EntryOrientationPolicy {
  /// 不改变当前方向 (`keepCurrent`).
  keepCurrent('不改变当前方向'),

  /// 按视频方向 (`video`).
  video('按视频方向'),

  /// 强制竖屏 (`portrait`).
  portrait('强制竖屏'),

  /// 强制横屏 (`landscape`).
  landscape('强制横屏'),

  /// 竖屏视频或屏幕接近方形（长宽比小于 1.2，如折叠屏内屏）时竖屏，否则横屏 (`ratio`).
  ratio('竖屏视频或屏幕接近方形（长宽比小于 1.2，如折叠屏内屏）时竖屏，否则横屏'),

  /// 正竖屏 (`portraitUp`).
  portraitUp('正竖屏'),

  /// 倒竖屏 (`portraitDown`).
  portraitDown('倒竖屏'),

  /// 左横屏 (`landscapeLeft`).
  landscapeLeft('左横屏'),

  /// 右横屏 (`landscapeRight`).
  landscapeRight('右横屏'),

  /// 触发时手机所处的方向 (`triggerDirection`).
  triggerDirection('触发时手机所处的方向');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [EntryOrientationPolicy] option with display description [desc].
  const EntryOrientationPolicy(this.desc);
}

/// Reason that triggered entering fullscreen.
enum FullscreenEntryCause {
  /// `manual` value of [FullscreenEntryCause].
  manual,

  /// `playbackAuto` value of [FullscreenEntryCause].
  playbackAuto,

  /// `orientation` value of [FullscreenEntryCause].
  orientation,
}

/// Bitmask constants for [FullscreenEntryCause].
abstract final class FullscreenEntryCauseMask {
  /// Constant `manual` for [FullscreenEntryCauseMask].
  static const int manual = 1;

  /// Constant `playbackAuto` for [FullscreenEntryCauseMask].
  static const int playbackAuto = 2;

  /// Constant `orientation` for [FullscreenEntryCauseMask].
  static const int orientation = 4;

  /// Constant `all` for [FullscreenEntryCauseMask].
  static const int all = manual | playbackAuto | orientation;

  /// Evaluates or transforms [FullscreenEntryCauseMask] via `of`.
  static int of(FullscreenEntryCause cause) => switch (cause) {
    FullscreenEntryCause.manual => manual,
    FullscreenEntryCause.playbackAuto => playbackAuto,
    FullscreenEntryCause.orientation => orientation,
  };
}

/// Orientation behavior applied when exiting fullscreen.
enum ExitOrientationMode {
  /// 恢复为当前页面原本的旋转设置 (`restoreApp`).
  restoreApp('恢复为当前页面原本的旋转设置'),

  /// 保持播放器方向，之后继续正常旋转 (`keepPlayer`).
  keepPlayer('保持播放器方向，之后继续正常旋转'),

  /// 锁定为全屏时的方向 (`lockPlayer`).
  lockPlayer('锁定为全屏时的方向');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [ExitOrientationMode] option with display description [desc].
  const ExitOrientationMode(this.desc);
}

/// Bitmask constants representing the four physical screen orientations.
abstract final class OrientationMask {
  /// Constant `portraitUp` for [OrientationMask].
  static const int portraitUp = 1;

  /// Constant `portraitDown` for [OrientationMask].
  static const int portraitDown = 2;

  /// Constant `landscapeLeft` for [OrientationMask].
  static const int landscapeLeft = 4;

  /// Constant `landscapeRight` for [OrientationMask].
  static const int landscapeRight = 8;

  /// Constant `portrait` for [OrientationMask].
  static const int portrait = portraitUp | portraitDown;

  /// Constant `landscape` for [OrientationMask].
  static const int landscape = landscapeLeft | landscapeRight;

  /// Constant `all` for [OrientationMask].
  static const int all = portrait | landscape;
}

/// Bitmask constants controlling when manual-exit fullscreen veto unlocks.
abstract final class ManualExitVetoUnlockMask {
  /// Constant `leaveLandscape` for [ManualExitVetoUnlockMask].
  static const int leaveLandscape = 1;

  /// Constant `videoChange` for [ManualExitVetoUnlockMask].
  static const int videoChange = 2;

  /// Constant `manualFullscreen` for [ManualExitVetoUnlockMask].
  static const int manualFullscreen = 4;

  /// Constant `lockOnAnyExit` for [ManualExitVetoUnlockMask].
  static const int lockOnAnyExit = 8;

  /// Constant `defaultMask` for [ManualExitVetoUnlockMask].
  static const int defaultMask = videoChange | manualFullscreen;
}

/// Lifecycle stages managed independently by the orientation engine.
enum BrotherOrientationPhase {
  /// APP 普通页面 (`app`).
  app('APP 普通页面'),

  /// 视频非全屏 (`windowed`).
  windowed('视频非全屏'),

  /// 视频全屏 (`fullscreen`).
  fullscreen('视频全屏');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [BrotherOrientationPhase] option with display description [desc].
  const BrotherOrientationPhase(this.desc);
}

/// One-shot orientation action executed when entering or resuming a phase.
enum BrotherDirectionAction {
  /// 保持当前方向，不主动旋转 (`keepCurrent`).
  keepCurrent('保持当前方向，不主动旋转(发令)'),

  /// 锁定为当前方向 (`systemCurrent`).
  systemCurrent('定格为当前方向'),

  /// 恢复 APP 启动前的物理姿态 (`startupDirection`).
  startupDirection('恢复 APP 启动前的物理姿态'),

  /// 按视频横竖方向 (`video`).
  video('按视频横竖方向'),

  /// 竖屏视频或屏幕长宽比不到 16:9 时竖屏，否则横屏 (`ratio`).
  ratio('竖屏视频或屏幕接近方形（比例1.2，如折叠屏内屏）时竖屏，否则横屏'),

  /// 竖屏 (`portrait`).
  portrait('竖屏'),

  /// 横屏 (`landscape`).
  landscape('横屏'),

  /// 正竖屏 (`portraitUp`).
  portraitUp('正竖屏'),

  /// 倒竖屏 (`portraitDown`).
  portraitDown('倒竖屏'),

  /// 左横屏 (`landscapeLeft`).
  landscapeLeft('左横屏'),

  /// 右横屏 (`landscapeRight`).
  landscapeRight('右横屏'),

  /// 触发时手机所处的方向 (`triggerDirection`).
  triggerDirection('触发时手机所处的方向'),

  /// 恢复 APP 启动后的逻辑方向 (`startupLogicalDirection`).
  startupLogicalDirection('恢复 APP 启动后的逻辑方向');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [BrotherDirectionAction] option with display description [desc].
  const BrotherDirectionAction(this.desc);
}

/// Continuous runtime rotation strategy active during a phase.
enum BrotherRuntimeMode {
  /// 沿用当前生效的方向设置，不重新指定 (`inheritRequest`).
  inheritRequest('沿用当前生效的方向设置，不重新指定'),

  /// 不指定，按系统默认处理（UNSPECIFIED） (`unspecified`).
  unspecified('不指定，按系统默认处理（UNSPECIFIED）'),

  /// 横屏（LANDSCAPE） (`landscape`).
  landscape('横屏（LANDSCAPE）'),

  /// 竖屏（PORTRAIT） (`portrait`).
  portrait('竖屏（PORTRAIT）'),

  /// 跟随系统旋转锁定，多数设备不含倒竖屏（USER） (`user`).
  user('跟随系统旋转锁定，多数设备不含倒竖屏（USER）'),

  /// 与下层界面方向相同（BEHIND） (`behind`).
  behind('与下层界面方向相同（BEHIND）'),

  /// 按传感器旋转，忽略旋转锁定，多数设备不含倒竖屏（SENSOR） (`sensor`).
  sensor('按传感器旋转，忽略旋转锁定，多数设备不含倒竖屏（SENSOR）'),

  /// 不使用传感器，保持设备自然方向（NOSENSOR） (`noSensor`).
  noSensor('不使用传感器，保持设备自然方向（NOSENSOR）'),

  /// 横屏，按传感器切换左右横屏（SENSOR_LANDSCAPE） (`sensorLandscape`).
  sensorLandscape('横屏，按传感器切换左右横屏（SENSOR_LANDSCAPE）'),

  /// 竖屏，按传感器切换正倒竖屏（SENSOR_PORTRAIT） (`sensorPortrait`).
  sensorPortrait('竖屏，按传感器切换正倒竖屏（SENSOR_PORTRAIT）'),

  /// 反向横屏（REVERSE_LANDSCAPE） (`reverseLandscape`).
  reverseLandscape('反向横屏（REVERSE_LANDSCAPE）'),

  /// 反向竖屏（REVERSE_PORTRAIT） (`reversePortrait`).
  reversePortrait('反向竖屏（REVERSE_PORTRAIT）'),

  /// 按传感器四向旋转，忽略旋转锁定（FULL_SENSOR） (`fullSensor`).
  fullSensor('按传感器四向旋转，忽略旋转锁定（FULL_SENSOR）'),

  /// 横屏，旋转锁定关闭时可切换左右横屏（USER_LANDSCAPE） (`userLandscape`).
  userLandscape('横屏，旋转锁定关闭时可切换左右横屏（USER_LANDSCAPE）'),

  /// 竖屏，旋转锁定关闭时可切换正倒竖屏（USER_PORTRAIT） (`userPortrait`).
  userPortrait('竖屏，旋转锁定关闭时可切换正倒竖屏（USER_PORTRAIT）'),

  /// 跟随系统旋转锁定，四向旋转（FULL_USER） (`fullUser`).
  fullUser('跟随系统旋转锁定，四向旋转（FULL_USER）'),

  /// 锁定当前方向（LOCKED） (`locked`).
  locked('锁定当前方向（LOCKED）'),

  /// 跟随系统旋转锁定，限于最终许可 (`followSystemAllowed`).
  followSystemAllowed('跟随系统旋转锁定，限于最终许可'),

  /// 忽略系统旋转锁定，限于最终许可 (`alwaysAutoAllowed`).
  alwaysAutoAllowed('忽略系统旋转锁定，限于最终许可'),

  /// 只读系统旋转开关：开启时锁定，关闭时四向旋转 (`systemGate`).
  systemGate('设置方向时看一次旋转锁：锁着就固定，没锁就四向转'),

  /// 由 APP 重力传感器控制 (`appGravity`).
  appGravity('由 APP 重力传感器控制'),

  /// 由系统建议旋转方向控制 (`proposedSystem`).
  proposedSystem('由系统建议旋转方向控制');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [BrotherRuntimeMode] option with display description [desc].
  const BrotherRuntimeMode(this.desc);
}

/// Timing for activating a phase runtime rotation mode.
enum BrotherRuntimeActivation {
  /// 立即生效 (`immediate`).
  immediate('立即生效'),

  /// 手机首次转动后生效 (`afterSourceChange`).
  afterSourceChange('手机首次转动后生效');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [BrotherRuntimeActivation] option with display description [desc].
  const BrotherRuntimeActivation(this.desc);
}

/// Reference basis used to compute allowed orientations for a phase.
enum BrotherAllowedBasis {
  /// 固定允许的方向（手工选择） (`fixed`).
  fixed('固定允许的方向（手工选择）'),

  /// 与进入时同大方向 (`entryAxis`).
  entryAxis('和进入时同为横屏或竖屏'),

  /// 仅限进入时具体方向 (`entryExact`).
  entryExact('只能是进入时那一方向');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [BrotherAllowedBasis] option with display description [desc].
  const BrotherAllowedBasis(this.desc);
}

/// Axis condition for latching into an alternate runtime rotation mode.
enum BrotherRuntimeLatchAxis {
  /// 关闭 (`off`).
  off('关闭'),

  /// 处于竖屏时（含进入时已为竖屏） (`portrait`).
  portrait('处于竖屏时（含进入时已为竖屏）'),

  /// 处于横屏时（含进入时已为横屏） (`landscape`).
  landscape('处于横屏时（含进入时已为横屏）'),

  /// 由横屏转为竖屏时（不含进入时已为竖屏） (`portraitEdge`).
  portraitEdge('由横屏转为竖屏时（不含进入时已为竖屏）'),

  /// 由竖屏转为横屏时（不含进入时已为横屏） (`landscapeEdge`).
  landscapeEdge('由竖屏转为横屏时（不含进入时已为横屏）');

  /// Human-readable description of this option.
  final String desc;

  /// Creates a [BrotherRuntimeLatchAxis] option with display description [desc].
  const BrotherRuntimeLatchAxis(this.desc);

  /// Whether `targetsLandscape` applies to this option.
  bool get targetsLandscape =>
      this == BrotherRuntimeLatchAxis.landscape ||
      this == BrotherRuntimeLatchAxis.landscapeEdge;

  /// Whether `edgeTriggered` applies to this option.
  bool get edgeTriggered =>
      this == BrotherRuntimeLatchAxis.portraitEdge ||
      this == BrotherRuntimeLatchAxis.landscapeEdge;
}

/// Complete orientation policy configuration for a single [BrotherOrientationPhase].
final class BrotherPhaseConfig {
  /// Creates a [BrotherPhaseConfig] instance.
  const BrotherPhaseConfig({
    required this.enterAction,
    required this.resumeAction,
    required this.runtimeMode,
    required this.runtimeActivation,
    required this.allowedBasis,
    required this.allowedMask,
    required this.gravityFollowSystemLock,
    required this.angleDegrees,
    this.resumePortraitRuntimeMode,
    this.resumeLandscapeRuntimeMode,
    this.runtimeLatchAxis = BrotherRuntimeLatchAxis.off,
    this.runtimeLatchMode = BrotherRuntimeMode.locked,
  });

  /// Constant `defaultApp` for [BrotherPhaseConfig].
  static const defaultApp = BrotherPhaseConfig(
    enterAction: BrotherDirectionAction.keepCurrent,
    resumeAction: BrotherDirectionAction.keepCurrent,
    runtimeMode: BrotherRuntimeMode.noSensor,
    runtimeActivation: BrotherRuntimeActivation.immediate,
    allowedBasis: BrotherAllowedBasis.fixed,
    allowedMask: OrientationMask.all,
    gravityFollowSystemLock: true,
    angleDegrees: 30,
    runtimeLatchAxis: BrotherRuntimeLatchAxis.off,
    runtimeLatchMode: BrotherRuntimeMode.followSystemAllowed,
  );

  /// Constant `defaultWindowed` for [BrotherPhaseConfig].
  static const defaultWindowed = BrotherPhaseConfig(
    enterAction: BrotherDirectionAction.keepCurrent,
    resumeAction: BrotherDirectionAction.keepCurrent,
    runtimeMode: BrotherRuntimeMode.noSensor,
    runtimeActivation: BrotherRuntimeActivation.immediate,
    allowedBasis: BrotherAllowedBasis.fixed,
    allowedMask: OrientationMask.all,
    gravityFollowSystemLock: true,
    angleDegrees: 30,
    runtimeLatchAxis: BrotherRuntimeLatchAxis.off,
    runtimeLatchMode: BrotherRuntimeMode.locked,
  );

  /// Constant `defaultFullscreen` for [BrotherPhaseConfig].
  static const defaultFullscreen = BrotherPhaseConfig(
    enterAction: BrotherDirectionAction.video,
    resumeAction: BrotherDirectionAction.keepCurrent,
    runtimeMode: BrotherRuntimeMode.followSystemAllowed,
    runtimeActivation: BrotherRuntimeActivation.immediate,
    allowedBasis: BrotherAllowedBasis.entryAxis,
    allowedMask: OrientationMask.all,
    gravityFollowSystemLock: true,
    angleDegrees: 30,
    runtimeLatchAxis: BrotherRuntimeLatchAxis.off,
    runtimeLatchMode: BrotherRuntimeMode.locked,
  );

  /// Configured `enterAction` parameter.
  final BrotherDirectionAction enterAction;

  /// Configured `resumeAction` parameter.
  final BrotherDirectionAction resumeAction;

  /// Configured `runtimeMode` parameter.
  final BrotherRuntimeMode runtimeMode;

  /// Configured `runtimeActivation` parameter.
  final BrotherRuntimeActivation runtimeActivation;

  /// Configured `allowedBasis` parameter.
  final BrotherAllowedBasis allowedBasis;

  /// Configured `allowedMask` parameter.
  final int allowedMask;

  /// Configured `gravityFollowSystemLock` parameter.
  final bool gravityFollowSystemLock;

  /// Configured `angleDegrees` parameter.
  final int angleDegrees;

  /// Configured `resumePortraitRuntimeMode` parameter.
  final BrotherRuntimeMode? resumePortraitRuntimeMode;

  /// Configured `resumeLandscapeRuntimeMode` parameter.
  final BrotherRuntimeMode? resumeLandscapeRuntimeMode;

  /// Configured `runtimeLatchAxis` parameter.
  final BrotherRuntimeLatchAxis runtimeLatchAxis;

  /// Configured `runtimeLatchMode` parameter.
  final BrotherRuntimeMode runtimeLatchMode;

  /// Evaluates or transforms [BrotherPhaseConfig] via `copyWith`.
  BrotherPhaseConfig copyWith({
    BrotherDirectionAction? enterAction,
    BrotherDirectionAction? resumeAction,
    BrotherRuntimeMode? runtimeMode,
    BrotherRuntimeActivation? runtimeActivation,
    BrotherAllowedBasis? allowedBasis,
    int? allowedMask,
    bool? gravityFollowSystemLock,
    int? angleDegrees,
    BrotherRuntimeLatchAxis? runtimeLatchAxis,
    BrotherRuntimeMode? runtimeLatchMode,
  }) => BrotherPhaseConfig(
    enterAction: enterAction ?? this.enterAction,
    resumeAction: resumeAction ?? this.resumeAction,
    runtimeMode: runtimeMode ?? this.runtimeMode,
    runtimeActivation: runtimeActivation ?? this.runtimeActivation,
    allowedBasis: allowedBasis ?? this.allowedBasis,
    allowedMask: allowedMask ?? this.allowedMask,
    gravityFollowSystemLock:
        gravityFollowSystemLock ?? this.gravityFollowSystemLock,
    angleDegrees: angleDegrees ?? this.angleDegrees,
    resumePortraitRuntimeMode: resumePortraitRuntimeMode,
    resumeLandscapeRuntimeMode: resumeLandscapeRuntimeMode,
    runtimeLatchAxis: runtimeLatchAxis ?? this.runtimeLatchAxis,
    runtimeLatchMode: runtimeLatchMode ?? this.runtimeLatchMode,
  );

  /// Evaluates or transforms [BrotherPhaseConfig] via `withResumeRuntime`.
  BrotherPhaseConfig withResumeRuntime({
    required bool landscape,
    required BrotherRuntimeMode? mode,
  }) => BrotherPhaseConfig(
    enterAction: enterAction,
    resumeAction: resumeAction,
    runtimeMode: runtimeMode,
    runtimeActivation: runtimeActivation,
    allowedBasis: allowedBasis,
    allowedMask: allowedMask,
    gravityFollowSystemLock: gravityFollowSystemLock,
    angleDegrees: angleDegrees,
    resumePortraitRuntimeMode: landscape ? resumePortraitRuntimeMode : mode,
    resumeLandscapeRuntimeMode: landscape ? mode : resumeLandscapeRuntimeMode,
    runtimeLatchAxis: runtimeLatchAxis,
    runtimeLatchMode: runtimeLatchMode,
  );

  /// Evaluates or transforms [BrotherPhaseConfig] via `runtimeForResume`.
  BrotherRuntimeMode runtimeForResume(int directionBit) =>
      (directionBit & OrientationMask.landscape != 0
          ? resumeLandscapeRuntimeMode
          : resumePortraitRuntimeMode) ??
      runtimeMode;

  /// Evaluates or transforms [BrotherPhaseConfig] via `effectiveForResume`.
  BrotherPhaseConfig effectiveForResume({
    required bool resume,
    required int directionBit,
  }) {
    if (!resume) return this;
    final selected = runtimeForResume(directionBit);
    return selected == runtimeMode ? this : copyWith(runtimeMode: selected);
  }

  List<Object> toStorage() => [
    enterAction.index,
    resumeAction.index,
    runtimeMode.index,
    runtimeActivation.index,
    allowedBasis.index,
    allowedMask,
    gravityFollowSystemLock,
    angleDegrees,
    resumePortraitRuntimeMode?.index ?? -1,
    resumeLandscapeRuntimeMode?.index ?? -1,
    runtimeLatchAxis.index,
    runtimeLatchMode.index,
  ];

  static BrotherPhaseConfig fromStorage(List raw) {
    final resumePortrait = raw[8] as int;
    final resumeLandscape = raw[9] as int;
    return BrotherPhaseConfig(
      enterAction: BrotherDirectionAction.values[raw[0] as int],
      resumeAction: BrotherDirectionAction.values[raw[1] as int],
      runtimeMode: BrotherRuntimeMode.values[raw[2] as int],
      runtimeActivation: BrotherRuntimeActivation.values[raw[3] as int],
      allowedBasis: BrotherAllowedBasis.values[raw[4] as int],
      allowedMask: raw[5] as int,
      gravityFollowSystemLock: raw[6] as bool,
      angleDegrees: raw[7] as int,
      resumePortraitRuntimeMode: resumePortrait == -1
          ? null
          : BrotherRuntimeMode.values[resumePortrait],
      resumeLandscapeRuntimeMode: resumeLandscape == -1
          ? null
          : BrotherRuntimeMode.values[resumeLandscape],
      runtimeLatchAxis: BrotherRuntimeLatchAxis.values[raw[10] as int],
      runtimeLatchMode: BrotherRuntimeMode.values[raw[11] as int],
    );
  }
}

/// Bitmask constants for active orientation signal sources.
abstract final class BrotherOrientationSignalMask {
  /// Constant `window` for [BrotherOrientationSignalMask].
  static const int window = 1;

  /// Constant `proposedSystem` for [BrotherOrientationSignalMask].
  static const int proposedSystem = 2;

  /// Constant `appGravity` for [BrotherOrientationSignalMask].
  static const int appGravity = 4;

  /// Constant `all` for [BrotherOrientationSignalMask].
  static const int all = window | proposedSystem | appGravity;
}

/// Bitmask constants matching video orientation against trigger orientation.
abstract final class BrotherTriggerTargetMask {
  /// Constant `landscapeVideoLandscape` for [BrotherTriggerTargetMask].
  static const int landscapeVideoLandscape = 1;

  /// Constant `landscapeVideoPortrait` for [BrotherTriggerTargetMask].
  static const int landscapeVideoPortrait = 2;

  /// Constant `portraitVideoLandscape` for [BrotherTriggerTargetMask].
  static const int portraitVideoLandscape = 4;

  /// Constant `portraitVideoPortrait` for [BrotherTriggerTargetMask].
  static const int portraitVideoPortrait = 8;

  /// Constant `allLandscape` for [BrotherTriggerTargetMask].
  static const int allLandscape =
      landscapeVideoLandscape | portraitVideoLandscape;

  /// Constant `allPortrait` for [BrotherTriggerTargetMask].
  static const int allPortrait = landscapeVideoPortrait | portraitVideoPortrait;

  /// Constant `matchVideo` for [BrotherTriggerTargetMask].
  static const int matchVideo = landscapeVideoLandscape | portraitVideoPortrait;

  /// Constant `oppositeVideo` for [BrotherTriggerTargetMask].
  static const int oppositeVideo =
      landscapeVideoPortrait | portraitVideoLandscape;

  /// Constant `all` for [BrotherTriggerTargetMask].
  static const int all = allLandscape | allPortrait;
}

/// Reason that triggered exiting fullscreen.
enum FullscreenExitCause {
  /// `manual` value of [FullscreenExitCause].
  manual,

  /// `playbackAuto` value of [FullscreenExitCause].
  playbackAuto,

  /// `orientation` value of [FullscreenExitCause].
  orientation,
}

/// Bitmask constants for [FullscreenExitCause].
abstract final class FullscreenExitCauseMask {
  /// Constant `manual` for [FullscreenExitCauseMask].
  static const int manual = 1;

  /// Constant `playbackAuto` for [FullscreenExitCauseMask].
  static const int playbackAuto = 2;

  /// Constant `orientation` for [FullscreenExitCauseMask].
  static const int orientation = 4;

  /// Constant `all` for [FullscreenExitCauseMask].
  static const int all = manual | playbackAuto | orientation;

  /// Evaluates or transforms [FullscreenExitCauseMask] via `of`.
  static int of(FullscreenExitCause cause) => switch (cause) {
    FullscreenExitCause.manual => manual,
    FullscreenExitCause.playbackAuto => playbackAuto,
    FullscreenExitCause.orientation => orientation,
  };
}