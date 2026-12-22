import 'package:brother_orientation/src/orientation_mode.dart';
import 'package:brother_orientation/src/orientation_platform.dart';
import 'package:brother_orientation/src/orientation_storage.dart';
import 'package:brother_orientation/src/orientation_system.dart';
import 'package:flutter/services.dart' show SystemChrome, SystemUiOverlay;

abstract final class IosOrientationKeys {
  static const String statusBarAnim = 'iosStatusBarAnim';
  static const String statusBarStyle = 'iosStatusBarStyle';
  static const String homeIndicatorAutoHide = 'iosHomeIndicatorAutoHide';
  static const String deferSystemGesturesMask = 'iosDeferSystemGesturesMask';

  static const List<String> presetKeys = [
    statusBarAnim,
    statusBarStyle,
    homeIndicatorAutoHide,
    deferSystemGesturesMask,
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
}

Future<void> applyIosBrotherRuntimeMode(BrotherRuntimeMode mode) async {
  switch (mode) {
    case BrotherRuntimeMode.unspecified:
      await followSystemMode();
    case BrotherRuntimeMode.landscape:
      await landscapeLeftMode();
    case BrotherRuntimeMode.portrait:
    case BrotherRuntimeMode.noSensor:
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