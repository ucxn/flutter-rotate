import 'package:brother_orientation/src/orientation_mode.dart';
import 'package:brother_orientation/src/orientation_platform.dart';
import 'package:brother_orientation/src/orientation_storage.dart';
import 'package:brother_orientation/src/orientation_system.dart';
import 'package:flutter/services.dart' show SystemChrome, SystemUiOverlay;

enum IosBrotherRuntimeMode {
  inheritRequest(
    '沿用当前生效的方向设置，不重新指定',
    'like：沿用当前生效的方向设置',
    0xFF607D8B,
  ),
  unspecified(
    '交由系统默认处理',
    'like：不指定（UNSPECIFIED）',
    0xFF009688,
  ),
  followSystemAllowed(
    '系统白名单调度（遵守旋转锁）',
    'like：跟随系统旋转锁定，限于最终许可',
    0xFF1976D2,
  ),
  physicalDriveAllowed(
    '硬件物理姿态驱动（无视旋转锁，限于最终许可）',
    'like：APP 重力传感器 / 系统建议旋转方向控制',
    0xFFE65100,
  ),
  locked(
    '锁定当前方向',
    'like：锁定当前方向（LOCKED）',
    0xFF7B1FA2,
  ),
  portraitUp(
    '正竖屏',
    'like：竖屏',
    0xFF2E7D32,
  ),
  portraitDown(
    '倒竖屏（仅 iPad 完整支持）',
    'like：反向竖屏',
    0xFF558B2F,
  ),
  landscapeLeft(
    '左横屏',
    'like：横屏',
    0xFFD32F2F,
  ),
  landscapeRight(
    '右横屏',
    'like：反向横屏',
    0xFFC2185B,
  );

  final String desc;
  final String androidHint;
  final int colorValue;
  const IosBrotherRuntimeMode(this.desc, this.androidHint, this.colorValue);

  BrotherRuntimeMode toBrotherRuntimeMode() => switch (this) {
    IosBrotherRuntimeMode.inheritRequest => BrotherRuntimeMode.inheritRequest,
    IosBrotherRuntimeMode.unspecified => BrotherRuntimeMode.unspecified,
    IosBrotherRuntimeMode.followSystemAllowed =>
      BrotherRuntimeMode.followSystemAllowed,
    IosBrotherRuntimeMode.physicalDriveAllowed => BrotherRuntimeMode.appGravity,
    IosBrotherRuntimeMode.locked => BrotherRuntimeMode.locked,
    IosBrotherRuntimeMode.portraitUp => BrotherRuntimeMode.portrait,
    IosBrotherRuntimeMode.portraitDown => BrotherRuntimeMode.reversePortrait,
    IosBrotherRuntimeMode.landscapeLeft => BrotherRuntimeMode.landscape,
    IosBrotherRuntimeMode.landscapeRight => BrotherRuntimeMode.reverseLandscape,
  };
}

abstract final class IosOrientationKeys {
  static const String statusBarAnim = 'iosStatusBarAnim';
  static const String statusBarStyle = 'iosStatusBarStyle';
  static const String homeIndicatorAutoHide = 'iosHomeIndicatorAutoHide';
  static const String deferSystemGesturesMask = 'iosDeferSystemGesturesMask';
  static const String brotherAppRuntimeMode = 'iosBrotherAppRuntimeMode';
  static const String brotherWindowedRuntimeMode = 'iosBrotherWindowedRuntimeMode';
  static const String brotherFullscreenRuntimeMode = 'iosBrotherFullscreenRuntimeMode';
  static const String brotherAppResumeLandscapeMode =
      'iosBrotherAppResumeLandscapeMode';
  static const String brotherAppResumePortraitMode =
      'iosBrotherAppResumePortraitMode';
  static const String brotherAppLatchMode = 'iosBrotherAppLatchMode';
  static const String brotherWindowedResumeLandscapeMode =
      'iosBrotherWindowedResumeLandscapeMode';
  static const String brotherWindowedResumePortraitMode =
      'iosBrotherWindowedResumePortraitMode';

  static const List<String> presetKeys = [
    statusBarAnim,
    statusBarStyle,
    homeIndicatorAutoHide,
    deferSystemGesturesMask,
    brotherAppRuntimeMode,
    brotherWindowedRuntimeMode,
    brotherFullscreenRuntimeMode,
    brotherAppResumeLandscapeMode,
    brotherAppResumePortraitMode,
    brotherAppLatchMode,
    brotherWindowedResumeLandscapeMode,
    brotherWindowedResumePortraitMode,
  ];
}

abstract final class IosOrientationPref {
  static int get statusBarAnim => BrotherOrientationConfig.storage.read(
    IosOrientationKeys.statusBarAnim,
    defaultValue: 0,
  );

  static int get statusBarStyle => BrotherOrientationConfig.storage.read(
    IosOrientationKeys.statusBarStyle,
    defaultValue: 0,
  );

  static int get homeIndicatorAutoHide => BrotherOrientationConfig.storage.read(
    IosOrientationKeys.homeIndicatorAutoHide,
    defaultValue: 0,
  );

  static int get deferSystemGesturesMask => BrotherOrientationConfig.storage.read(
    IosOrientationKeys.deferSystemGesturesMask,
    defaultValue: -1,
  );

  static String brotherRuntimeKey(BrotherOrientationPhase phase) => switch (phase) {
    BrotherOrientationPhase.app => IosOrientationKeys.brotherAppRuntimeMode,
    BrotherOrientationPhase.windowed =>
      IosOrientationKeys.brotherWindowedRuntimeMode,
    BrotherOrientationPhase.fullscreen =>
      IosOrientationKeys.brotherFullscreenRuntimeMode,
  };

  static IosBrotherRuntimeMode brotherRuntimeMode(BrotherOrientationPhase phase) {
    final idx = BrotherOrientationConfig.storage.read(
      brotherRuntimeKey(phase),
      defaultValue: IosBrotherRuntimeMode.followSystemAllowed.index,
    );
    return IosBrotherRuntimeMode.values[idx];
  }

  static String brotherResumeRuntimeKey(
    BrotherOrientationPhase phase, {
    required bool landscape,
  }) => phase == BrotherOrientationPhase.app
      ? (landscape
            ? IosOrientationKeys.brotherAppResumeLandscapeMode
            : IosOrientationKeys.brotherAppResumePortraitMode)
      : (landscape
            ? IosOrientationKeys.brotherWindowedResumeLandscapeMode
            : IosOrientationKeys.brotherWindowedResumePortraitMode);

  static IosBrotherRuntimeMode? brotherResumeRuntimeMode(
    BrotherOrientationPhase phase, {
    required bool landscape,
  }) {
    final idx = BrotherOrientationConfig.storage.read(
      brotherResumeRuntimeKey(phase, landscape: landscape),
      defaultValue: -1,
    );
    return idx < 0 ? null : IosBrotherRuntimeMode.values[idx];
  }

  static IosBrotherRuntimeMode get brotherAppLatchMode {
    final idx = BrotherOrientationConfig.storage.read(
      IosOrientationKeys.brotherAppLatchMode,
      defaultValue: IosBrotherRuntimeMode.followSystemAllowed.index,
    );
    return IosBrotherRuntimeMode.values[idx];
  }
}

BrotherPhaseConfig resolveIosBrotherPhase(
  BrotherPhaseConfig base,
  BrotherOrientationPhase phase,
) => BrotherPhaseConfig(
  enterAction: base.enterAction,
  resumeAction: base.resumeAction,
  runtimeMode: IosOrientationPref.brotherRuntimeMode(
    phase,
  ).toBrotherRuntimeMode(),
  runtimeActivation: base.runtimeActivation,
  allowedBasis: base.allowedBasis,
  allowedMask: base.allowedMask,
  gravityFollowSystemLock: OrientationPlatform.virtualLock,
  angleDegrees: base.angleDegrees,
  resumePortraitRuntimeMode: phase == BrotherOrientationPhase.fullscreen
      ? null
      : IosOrientationPref.brotherResumeRuntimeMode(
          phase,
          landscape: false,
        )?.toBrotherRuntimeMode(),
  resumeLandscapeRuntimeMode: phase == BrotherOrientationPhase.fullscreen
      ? null
      : IosOrientationPref.brotherResumeRuntimeMode(
          phase,
          landscape: true,
        )?.toBrotherRuntimeMode(),
  runtimeLatchAxis: base.runtimeLatchAxis,
  runtimeLatchMode: phase == BrotherOrientationPhase.app
      ? IosOrientationPref.brotherAppLatchMode.toBrotherRuntimeMode()
      : base.runtimeLatchMode,
);

Future<void> applyIosBrotherRuntimeMode(BrotherRuntimeMode mode) async {
  switch (mode) {
    case BrotherRuntimeMode.unspecified:
      await followSystemMode();
    case BrotherRuntimeMode.landscape:
      await landscapeLeftMode();
    case BrotherRuntimeMode.portrait:
      await portraitUpMode();
    case BrotherRuntimeMode.reverseLandscape:
      await landscapeRightMode();
    case BrotherRuntimeMode.reversePortrait:
      await portraitDownMode();
    case BrotherRuntimeMode.locked:
      await lockedMode();
    default:
      break;
  }
}

bool _iosSystemBarsTouched = false;

Future<void> applyIosNormalSystemBars() async {
  final hideTop = OrientationPref.hideStatusBar;
  await SystemChrome.setEnabledSystemUIMode(
    hideTop ? .manual : .edgeToEdge,
    overlays: hideTop ? const [.bottom] : SystemUiOverlay.values,
  );
  final navMode = OrientationPref.hideNavBarMode;
  final homePref = IosOrientationPref.homeIndicatorAutoHide;
  final homeAutoHide =
      homePref == 0 ? (navMode == 1 ? 1 : -1) : (homePref == 2 ? 1 : 0);
  final deferPref = IosOrientationPref.deferSystemGesturesMask;
  final deferMask = deferPref < 0 ? (navMode == 2 ? 4 : -1) : deferPref;
  final anim = IosOrientationPref.statusBarAnim - 1;
  final style = IosOrientationPref.statusBarStyle;
  if (homeAutoHide < 0 && deferMask < 0 && anim < 0 && style == 0) {
    if (!_iosSystemBarsTouched) return;
  } else {
    _iosSystemBarsTouched = true;
  }
  await OrientationPlatform.setIosSystemBars([
    homeAutoHide,
    deferMask,
    anim,
    style,
  ]);
}

Future<void> applyIosFullscreenSystemBars() {
  _iosSystemBarsTouched = true;
  return SystemChrome.setEnabledSystemUIMode(.immersiveSticky).then(
    (_) => OrientationPlatform.setIosSystemBars([
      1,
      IosOrientationPref.deferSystemGesturesMask >= 0
          ? IosOrientationPref.deferSystemGesturesMask
          : 4,
      IosOrientationPref.statusBarAnim - 1,
      IosOrientationPref.statusBarStyle,
    ]),
  );
}