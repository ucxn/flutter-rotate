import 'dart:async';
import 'dart:io' show Platform;

import 'package:brother_orientation/src/ios_orientation.dart';
import 'package:brother_orientation/src/orientation_mode.dart';
import 'package:brother_orientation/src/orientation_platform.dart';
import 'package:brother_orientation/src/orientation_storage.dart';
import 'package:flutter/services.dart'
    show SystemChrome, SystemUiOverlay, DeviceOrientation;

int? _lastOrientationRequest;

Future<void>? _setPreferredOrientations(
  int request,
  List<DeviceOrientation> orientations, {
  int iosMask = 0,
}) {
  final key = 0x20000 | request;
  if (_lastOrientationRequest == key) return null;
  _lastOrientationRequest = key;
  final fut = SystemChrome.setPreferredOrientations(orientations);
  if (iosMask != 0 && Platform.isIOS) {
    return fut.then((_) => OrientationPlatform.setIosOrientationMask(iosMask));
  }
  return fut;
}

Future<void>? _setAndroidOrientation(int request) {
  final key =
      (OrientationPlatform.virtualLock ? 0x50000 : 0x10000) | (request & 0xFFFF);
  if (_lastOrientationRequest == key) return null;
  _lastOrientationRequest = key;
  return OrientationPlatform.setAndroidRequestedOrientation(request);
}

Future<void>? portraitUpMode() {
  if (Platform.isAndroid) {
    return _setAndroidOrientation(AndroidRequestedOrientation.portrait);
  }
  return _setPreferredOrientations(1, const [.portraitUp], iosMask: 1);
}

Future<void>? portraitDownMode() {
  if (Platform.isAndroid) {
    return _setAndroidOrientation(AndroidRequestedOrientation.reversePortrait);
  }
  return _setPreferredOrientations(2, const [.portraitDown], iosMask: 2);
}

Future<void>? landscapeLeftMode() {
  if (Platform.isAndroid) {
    return _setAndroidOrientation(AndroidRequestedOrientation.landscape);
  }
  return _setPreferredOrientations(4, const [.landscapeLeft], iosMask: 4);
}

Future<void>? landscapeRightMode() {
  if (Platform.isAndroid) {
    return _setAndroidOrientation(AndroidRequestedOrientation.reverseLandscape);
  }
  return _setPreferredOrientations(8, const [.landscapeRight], iosMask: 8);
}

Future<void>? fullMode() {
  if (Platform.isAndroid) {
    return _setAndroidOrientation(AndroidRequestedOrientation.fullUser);
  }
  return _setPreferredOrientations(
    OrientationMask.all,
    const [.portraitUp, .portraitDown, .landscapeLeft, .landscapeRight],
    iosMask: OrientationMask.all,
  );
}

Future<void>? followSystemMode() {
  if (Platform.isAndroid) {
    return _setAndroidOrientation(AndroidRequestedOrientation.unspecified);
  }
  return _setPreferredOrientations(16, const [], iosMask: OrientationMask.all);
}

Future<void>? fullSensorMode() {
  if (Platform.isAndroid) {
    return _setAndroidOrientation(AndroidRequestedOrientation.fullSensor);
  }
  return _setPreferredOrientations(
    0x100 | OrientationMask.all,
    const [.portraitUp, .portraitDown, .landscapeLeft, .landscapeRight],
    iosMask: 0x100 | OrientationMask.all,
  );
}

Future<void>? lockedMode() {
  if (Platform.isAndroid) {
    return _setAndroidOrientation(AndroidRequestedOrientation.locked);
  }
  if (Platform.isIOS) {
    return OrientationPlatform.currentOrientationBit().then((bit) {
      switch (bit) {
        case OrientationMask.portraitDown:
          return portraitDownMode();
        case OrientationMask.landscapeLeft:
          return landscapeLeftMode();
        case OrientationMask.landscapeRight:
          return landscapeRightMode();
        case OrientationMask.portraitUp:
          return portraitUpMode();
        default:
          return null;
      }
    });
  }
  return null;
}

Future<void>? androidRequestedOrientationMode(int request) {
  if (Platform.isAndroid) return _setAndroidOrientation(request);
  return null;
}

Future<void>? applyAutoOrientationMask(
  int mask, {
  required bool ignoreSystemLock,
}) {
  if (!Platform.isAndroid) {
    final orientations = <DeviceOrientation>[
      if (mask & OrientationMask.portraitUp != 0) .portraitUp,
      if (mask & OrientationMask.portraitDown != 0) .portraitDown,
      if (mask & OrientationMask.landscapeLeft != 0) .landscapeLeft,
      if (mask & OrientationMask.landscapeRight != 0) .landscapeRight,
    ];
    return _setPreferredOrientations(
      (ignoreSystemLock ? 0x120 : 32) | mask,
      orientations,
      iosMask: ignoreSystemLock ? (0x100 | mask) : mask,
    );
  }

  if (ignoreSystemLock) {
    final request = switch (mask) {
      OrientationMask.all => AndroidRequestedOrientation.fullSensor,
      OrientationMask.portrait => AndroidRequestedOrientation.sensorPortrait,
      OrientationMask.landscape => AndroidRequestedOrientation.sensorLandscape,
      13 => AndroidRequestedOrientation.sensor,
      OrientationMask.portraitUp => AndroidRequestedOrientation.portrait,
      OrientationMask.portraitDown =>
        AndroidRequestedOrientation.reversePortrait,
      OrientationMask.landscapeLeft =>
        AndroidRequestedOrientation.landscape,
      OrientationMask.landscapeRight =>
        AndroidRequestedOrientation.reverseLandscape,
      _ => null,
    };
    return request == null
        ? fullSensorMode()
        : _setAndroidOrientation(request);
  }

  final orientations = switch (mask) {
    OrientationMask.portraitUp => const [DeviceOrientation.portraitUp],
    OrientationMask.portraitDown => const [DeviceOrientation.portraitDown],
    OrientationMask.landscapeLeft => const [DeviceOrientation.landscapeLeft],
    OrientationMask.landscapeRight => const [DeviceOrientation.landscapeRight],
    OrientationMask.portrait => const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ],
    OrientationMask.landscape => const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
    13 => const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
    OrientationMask.all => const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
    _ => null,
  };
  return orientations == null
      ? followSystemMode()
      : _setPreferredOrientations(64 | mask, orientations);
}

bool _showSystemBar = true;
bool _androidNativeBarsTouched = false;
int _systemBarMask = 0;
bool get showSystemBar_ => _showSystemBar;

Future<void> _applyNormalSystemBar({bool startup = false}) async {
  if (Platform.isAndroid) {
    final hideTop = OrientationPref.hideStatusBar;
    final navMode = OrientationPref.hideNavBarMode;
    final hideBot = navMode != 0;
    final hideCap = OrientationPref.androidHideCaptionBar;
    final advBehavior = OrientationPref.androidSystemBarsBehavior;
    final cutout = OrientationPref.androidCutoutMode;
    final statusContrast = OrientationPref.androidStatusBarContrast;
    final navContrast = OrientationPref.androidNavBarContrast;
    final hideMask = (hideTop ? 1 : 0) | (hideBot ? 2 : 0) | (hideCap ? 4 : 0);
    final effectiveBehavior = advBehavior != 0 ? advBehavior : (navMode == 2 ? 2 : (hideMask != 0 ? 1 : 0));
    final useChromeOnly = advBehavior == 3 || advBehavior == 4 || advBehavior == 5;
    if (advBehavior == 3) {
      await SystemChrome.setEnabledSystemUIMode(.leanBack);
    } else if (advBehavior == 4) {
      await SystemChrome.setEnabledSystemUIMode(.edgeToEdge);
    } else if (advBehavior == 5) {
      await SystemChrome.setEnabledSystemUIMode(
        .manual,
        overlays: [
          if (!hideTop) .top,
          if (!hideBot) .bottom,
        ],
      );
    } else if (hideMask == 0) {
      await (startup
          ? SystemChrome.setEnabledSystemUIMode(.edgeToEdge)
          : SystemChrome.setEnabledSystemUIMode(
              BrotherOrientationConfig.androidSdkInt < 29 ? .manual : .edgeToEdge,
              overlays: SystemUiOverlay.values,
            ));
      if (cutout == 0 &&
          statusContrast == 0 &&
          navContrast == 0 &&
          !_androidNativeBarsTouched) {
        return;
      }
    } else if (BrotherOrientationConfig.androidSdkInt < 30) {
      await switch (hideMask & 3) {
        0 => SystemChrome.setEnabledSystemUIMode(.edgeToEdge),
        1 => SystemChrome.setEnabledSystemUIMode(.manual, overlays: const [.bottom]),
        2 => SystemChrome.setEnabledSystemUIMode(.manual, overlays: const [.top]),
        _ => SystemChrome.setEnabledSystemUIMode(
          effectiveBehavior == 2 ? .immersiveSticky : .immersive,
        ),
      };
    }
    _androidNativeBarsTouched = !useChromeOnly && hideMask != 0;
    await OrientationPlatform.setAndroidSystemBars([
      useChromeOnly ? -1 : hideMask,
      effectiveBehavior == 2 ? 2 : 1,
      cutout,
      statusContrast,
      navContrast,
    ]);
    return;
  }

  if (Platform.isIOS) {
    await applyIosNormalSystemBars();
    return;
  }

  await switch (_systemBarMask) {
    1 => SystemChrome.setEnabledSystemUIMode(.manual, overlays: const [.bottom]),
    2 => SystemChrome.setEnabledSystemUIMode(.manual, overlays: const [.top]),
    3 => SystemChrome.setEnabledSystemUIMode(.immersiveSticky),
    _ => SystemChrome.setEnabledSystemUIMode(.edgeToEdge),
  };
}

Future<void>? applyStartupSystemBar() => _applyNormalSystemBar(startup: true);

Future<void>? applySystemBarPreferences() {
  _systemBarMask =
      (OrientationPref.hideStatusBar ? 1 : 0) |
      (OrientationPref.hideNavBarMode != 0 ? 2 : 0);
  return _showSystemBar ? _applyNormalSystemBar() : null;
}

Future<void>? setSystemBarMask(int mask) {
  if (_systemBarMask == mask) return null;
  _systemBarMask = mask;
  return _showSystemBar ? _applyNormalSystemBar() : null;
}

Future<void>? hideSystemBar() {
  if (!_showSystemBar) {
    return null;
  }
  _showSystemBar = false;
  if (Platform.isAndroid) {
    return SystemChrome.setEnabledSystemUIMode(.immersiveSticky);
  }
  if (Platform.isIOS) {
    return applyIosFullscreenSystemBars();
  }
  return SystemChrome.setEnabledSystemUIMode(.immersiveSticky);
}

//退出全屏显示
Future<void>? showSystemBar() {
  if (_showSystemBar) {
    return null;
  }
  _showSystemBar = true;
  return _applyNormalSystemBar();
}