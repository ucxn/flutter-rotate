import 'dart:io' show Platform;

import 'package:bro_rotate/src/fullscreen_mode.dart';
import 'package:bro_rotate/src/orientation_mode.dart';
import 'package:flutter/foundation.dart' show VoidCallback;

/// 宿主注入的键值存储适配器（默认回退为内存 Map，便于独立测试或快速接入）。
class BrotherOrientationStorage {
  /// Reads a stored value by [key], returning [defaultValue] if absent.
  final dynamic Function(String key, {dynamic defaultValue}) read;

  /// Persists [value] under [key].
  final Future<void> Function(String key, dynamic value) write;

  /// Removes the entry stored at [key].
  final Future<void> Function(String key) delete;
  final bool Function(String key)? _containsKey;
  final Future<void> Function(Map<String, dynamic> entries)? _writeAll;
  final Future<void> Function(Iterable<String> keys)? _deleteAll;

  /// Creates a storage adapter backed by host callbacks.
  const BrotherOrientationStorage({
    required this.read,
    required this.write,
    required this.delete,
    bool Function(String key)? containsKey,
    Future<void> Function(Map<String, dynamic> entries)? writeAll,
    Future<void> Function(Iterable<String> keys)? deleteAll,
  }) : _containsKey = containsKey,
       _writeAll = writeAll,
       _deleteAll = deleteAll;

  /// Creates an in-memory storage adapter that resets on app restart.
  factory BrotherOrientationStorage.memory() {
    final data = <String, dynamic>{};
    return BrotherOrientationStorage(
      read: (key, {defaultValue}) =>
          data.containsKey(key) ? data[key] : defaultValue,
      write: (key, value) async => data[key] = value,
      delete: (key) async => data.remove(key),
      containsKey: data.containsKey,
    );
  }

  /// Reads [key] from storage with an optional [defaultValue].
  dynamic get(String key, {dynamic defaultValue}) =>
      read(key, defaultValue: defaultValue);

  /// Returns whether [key] exists in storage.
  bool containsKey(String key) =>
      _containsKey?.call(key) ?? (read(key) != null);

  /// Writes [value] to [key] in storage.
  Future<void> put(String key, dynamic value) => write(key, value);

  /// Writes multiple [entries] to storage.
  Future<void> putAll(Map<String, dynamic> entries) async {
    if (_writeAll case final fn?) {
      await fn(entries);
      return;
    }
    for (final e in entries.entries) {
      await write(e.key, e.value);
    }
  }

  /// Deletes all [keys] from storage.
  Future<void> deleteAll(Iterable<String> keys) async {
    if (_deleteAll case final fn?) {
      await fn(keys);
      return;
    }
    for (final k in keys) {
      await delete(k);
    }
  }
}

/// 插件全局配置入口；宿主在 `OrientationPolicy.initialize()` 之前调用一次 `configure()`。
abstract final class BrotherOrientationConfig {
  /// Active storage adapter used by the orientation engine.
  static BrotherOrientationStorage storage = BrotherOrientationStorage.memory();
  static int Function() _androidSdkInt = () => 34;
  static bool Function() _isTablet = () => false;
  static VoidCallback? _onAppUpdate;

  /// Current Android SDK integer version reported by the host app.
  static int get androidSdkInt => _androidSdkInt();

  /// Whether the host app considers the current device a tablet.
  static bool get isTablet => _isTablet();

  /// Triggers the host-provided root rebuild callback when canvas rotation changes.
  static void notifyAppUpdate() => _onAppUpdate?.call();

  /// Configures storage and host callbacks before `OrientationPolicy.initialize()`.
  static void configure({
    BrotherOrientationStorage? storage,
    int Function()? androidSdkInt,
    bool Function()? isTablet,
    VoidCallback? onAppUpdate,
  }) {
    if (storage != null) BrotherOrientationConfig.storage = storage;
    if (androidSdkInt != null) _androidSdkInt = androidSdkInt;
    if (isTablet != null) _isTablet = isTablet;
    if (onAppUpdate != null) _onAppUpdate = onAppUpdate;
  }
}

/// 全部旋转策略存储键名（与 PiliBro 原键名 100% 一致，无缝承接既有配置）。
abstract final class OrientationKeys {
  static const String advancedAngleDegrees = 'advancedAngleDegrees';
  static const String advancedAppInitialOrientation =
      'advancedAppInitialOrientation';
  static const String advancedAppRotationMode = 'advancedAppRotationMode';
  static const String advancedAutoEntryOrientation =
      'advancedAutoEntryOrientation';
  static const String advancedAutoExitCauses = 'advancedAutoExitCauses';
  static const String advancedEnterTriggerSource = 'advancedEnterTriggerSource';
  static const String advancedExitOrientationMode =
      'advancedExitOrientationMode';
  static const String advancedExitTriggerSource = 'advancedExitTriggerSource';
  static const String advancedFullScreenAllowedOrientation =
      'advancedFullScreenAllowedOrientation';
  static const String advancedFullScreenRotationSource =
      'advancedFullScreenRotationSource';
  static const String advancedGravityFollowSystemLock =
      'advancedGravityFollowSystemLock';
  static const String advancedLandscapeEnter = 'advancedLandscapeEnter';
  static const String advancedManualEntryOrientation =
      'advancedManualEntryOrientation';
  static const String advancedManualExitConfirmations =
      'advancedManualExitConfirmations';
  static const String advancedOrientationEntryOrientation =
      'advancedOrientationEntryOrientation';
  static const String advancedPortraitExit = 'advancedPortraitExit';
  static const String advancedTriggerContent = 'advancedTriggerContent';
  static const String advancedWindowedPlayerRotationMode =
      'advancedWindowedPlayerRotationMode';
  static const String angleDegrees = 'angleDegrees';
  static const String appInitialOrientation = 'appInitialOrientation';
  static const String appRotationMode = 'appRotationMode';
  static const String windowedPlayerRotationMode = 'windowedPlayerRotationMode';
  static const String bedDaySlot = 'bedDaySlot';
  static const String bedEnd = 'bedEnd';
  static const String bedEnterOnStartupOnly = 'bedEnterOnStartupOnly';
  static const String bedEnterOnAppLatch = 'bedEnterOnAppLatch';
  static const String bedMode = 'bedMode';
  static const String bedNightSlot = 'bedNightSlot';
  static const String bedPresetSlot = 'bedPresetSlot';
  static const String bedPresetSlots = 'bedPresetSlots';
  static const String bedStart = 'bedStart';
  static const String brotherAppPhase = 'brotherAppPhase';
  static const String brotherAutoExitCauses = 'brotherAutoExitCauses';
  static const String brotherEnterSignalMask = 'brotherEnterSignalMask';
  static const String brotherEnterSignalRequired = 'brotherEnterSignalRequired';
  static const String brotherEnterTargetMask = 'brotherEnterTargetMask';
  static const String brotherExitSignalMask = 'brotherExitSignalMask';
  static const String brotherExitSignalRequired = 'brotherExitSignalRequired';
  static const String brotherExitTargetMask = 'brotherExitTargetMask';
  static const String brotherFullscreenEnterOverrideMask =
      'brotherFullscreenEnterOverrideMask';
  static const String brotherFullscreenManualEnter =
      'brotherFullscreenManualEnter';
  static const String brotherFullscreenOrientationEnter =
      'brotherFullscreenOrientationEnter';
  static const String brotherFullscreenPhase = 'brotherFullscreenPhase';
  static const String brotherFullscreenPlaybackEnter =
      'brotherFullscreenPlaybackEnter';
  static const String brotherLandscapeEnter = 'brotherLandscapeEnter';
  static const String brotherManualExitConfirmations =
      'brotherManualExitConfirmations';
  static const String brotherManualExitSignalMask =
      'brotherManualExitSignalMask';
  static const String brotherManualExitSignalRequired =
      'brotherManualExitSignalRequired';
  static const String brotherPortraitExit = 'brotherPortraitExit';
  static const String brotherWindowedManualResume =
      'brotherWindowedManualResume';
  static const String brotherWindowedOrientationResume =
      'brotherWindowedOrientationResume';
  static const String brotherWindowedPhase = 'brotherWindowedPhase';
  static const String brotherWindowedPlaybackResume =
      'brotherWindowedPlaybackResume';
  static const String brotherWindowedResumeOverrideMask =
      'brotherWindowedResumeOverrideMask';
  static const String controlsLockOrientation = 'controlsLockOrientation';
  static const String exitOrientationMode = 'exitOrientationMode';
  static const String finalDirectionMask = 'finalDirectionMask';
  static const String fullScreenAllowedOrientation =
      'fullScreenAllowedOrientation';
  static const String fullScreenMode = 'fullScreenMode';
  static const String fullScreenRotationSource = 'fullScreenRotationSource';
  static const String gravityFollowSystemLock = 'gravityFollowSystemLock';
  static const String navBarMode = 'navBarMode';
  static const String hideStatusBar = 'hideStatusBar';
  static const String android14Plus = 'android14Plus';
  static const String androidHideCaptionBar = 'androidHideCaptionBar';
  static const String androidSystemBarsBehavior = 'androidSystemBarsBehavior';
  static const String androidCutoutMode = 'androidCutoutMode';
  static const String androidStatusBarContrast = 'androidStatusBarContrast';
  static const String androidNavBarContrast = 'androidNavBarContrast';
  static const String horizontalScreen = 'horizontalScreen';
  static const String manualVirtualLock = 'manualVirtualLock';
  static const String manualExitVetoUnlockMask = 'manualExitVetoUnlockMask';
  static const String orientationFullscreenTrigger =
      'orientationFullscreenTrigger';
  static const String orientationOverlay = 'orientationOverlay';
  static const String orientationPolicyMode = 'orientationPolicyMode';
  static const String orientationTriggerSource = 'orientationTriggerSource';
  static const String removeSafeAreaLandscape = 'removeSafeAreaLandscape';
  static const String removeSafeAreaPortrait = 'removeSafeAreaPortrait';
}

/// 全部旋转策略偏好读取器。
abstract final class OrientationPref {
  static int get advancedAngleDegrees => BrotherOrientationConfig.storage.read(
    OrientationKeys.advancedAngleDegrees,
    defaultValue: 30,
  );

  static AppInitialOrientation get advancedAppInitialOrientation =>
      AppInitialOrientation.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedAppInitialOrientation,
        defaultValue: AppInitialOrientation.portraitUp.index,
      )];

  static AppRotationMode get advancedAppRotationMode =>
      AppRotationMode.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedAppRotationMode,
        defaultValue: AppRotationMode.lockInitial.index,
      )];

  static EntryOrientationPolicy get advancedAutoEntryOrientation =>
      EntryOrientationPolicy.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedAutoEntryOrientation,
        defaultValue: EntryOrientationPolicy.video.index,
      )];

  static int get advancedAutoExitCauses =>
      BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedAutoExitCauses,
        defaultValue: FullscreenEntryCauseMask.all,
      );

  static OrientationTriggerSource get advancedEnterTriggerSource =>
      OrientationTriggerSource.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedEnterTriggerSource,
        defaultValue: OrientationTriggerSource.appGravity.index,
      )];

  static ExitOrientationMode get advancedExitOrientationMode =>
      ExitOrientationMode.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedExitOrientationMode,
        defaultValue: ExitOrientationMode.restoreApp.index,
      )];

  static OrientationTriggerSource get advancedExitTriggerSource =>
      OrientationTriggerSource.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedExitTriggerSource,
        defaultValue: OrientationTriggerSource.appGravity.index,
      )];

  static FullScreenAllowedOrientation
  get advancedFullScreenAllowedOrientation =>
      FullScreenAllowedOrientation.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedFullScreenAllowedOrientation,
        defaultValue: FullScreenAllowedOrientation.entryAxis.index,
      )];

  static FullScreenRotationSource get advancedFullScreenRotationSource =>
      FullScreenRotationSource.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedFullScreenRotationSource,
        defaultValue: FullScreenRotationSource.alwaysAuto.index,
      )];

  static bool get advancedGravityFollowSystemLock =>
      BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedGravityFollowSystemLock,
        defaultValue: true,
      );

  static bool get advancedLandscapeEnter => BrotherOrientationConfig.storage
      .read(OrientationKeys.advancedLandscapeEnter, defaultValue: true);

  static EntryOrientationPolicy get advancedManualEntryOrientation =>
      EntryOrientationPolicy.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedManualEntryOrientation,
        defaultValue: EntryOrientationPolicy.video.index,
      )];

  static int get advancedManualExitConfirmations => BrotherOrientationConfig
      .storage
      .read(OrientationKeys.advancedManualExitConfirmations, defaultValue: 0);

  static EntryOrientationPolicy get advancedOrientationEntryOrientation =>
      EntryOrientationPolicy.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedOrientationEntryOrientation,
        defaultValue: EntryOrientationPolicy.triggerDirection.index,
      )];

  static bool get advancedPortraitExit => BrotherOrientationConfig.storage.read(
    OrientationKeys.advancedPortraitExit,
    defaultValue: true,
  );

  static OrientationTriggerContent get advancedTriggerContent =>
      OrientationTriggerContent.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedTriggerContent,
        defaultValue: OrientationTriggerContent.landscapeVideo.index,
      )];

  static WindowedPlayerRotationMode get advancedWindowedPlayerRotationMode =>
      WindowedPlayerRotationMode.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.advancedWindowedPlayerRotationMode,
        defaultValue: WindowedPlayerRotationMode.inheritApp.index,
      )];

  static int get angleDegrees => BrotherOrientationConfig.storage.read(
    OrientationKeys.angleDegrees,
    defaultValue: 30,
  );

  static AppInitialOrientation get appInitialOrientation =>
      AppInitialOrientation.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.appInitialOrientation,
        defaultValue: AppInitialOrientation.system.index,
      )];

  static AppRotationMode get appRotationMode =>
      AppRotationMode.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.appRotationMode,
        defaultValue: AppRotationMode.lockInitial.index,
      )];

  static WindowedPlayerRotationMode get windowedPlayerRotationMode =>
      WindowedPlayerRotationMode.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.windowedPlayerRotationMode,
        defaultValue: WindowedPlayerRotationMode.followSystem.index,
      )];

  static int get bedDaySlot => BrotherOrientationConfig.storage.read(
    OrientationKeys.bedDaySlot,
    defaultValue: 0,
  );

  static int get bedEnd => BrotherOrientationConfig.storage.read(
    OrientationKeys.bedEnd,
    defaultValue: 540,
  );

  static bool get bedEnterOnStartupOnly => BrotherOrientationConfig.storage
      .read(OrientationKeys.bedEnterOnStartupOnly, defaultValue: false);

  static bool get bedEnterOnAppLatch => BrotherOrientationConfig.storage.read(
    OrientationKeys.bedEnterOnAppLatch,
    defaultValue: false,
  );

  static int get bedMode => BrotherOrientationConfig.storage.read(
    OrientationKeys.bedMode,
    defaultValue: 0,
  );

  static int get bedNightSlot => BrotherOrientationConfig.storage.read(
    OrientationKeys.bedNightSlot,
    defaultValue: 1,
  );

  static int get bedStart => BrotherOrientationConfig.storage.read(
    OrientationKeys.bedStart,
    defaultValue: 1410,
  );

  static BrotherPhaseConfig get brotherAppPhase {
    final raw = BrotherOrientationConfig.storage.read(
      OrientationKeys.brotherAppPhase,
    );
    return raw == null
        ? BrotherPhaseConfig.defaultApp
        : BrotherPhaseConfig.fromStorage(raw);
  }

  static int get brotherAutoExitCauses => BrotherOrientationConfig.storage.read(
    OrientationKeys.brotherAutoExitCauses,
    defaultValue:
        FullscreenEntryCauseMask.manual | FullscreenEntryCauseMask.orientation,
  );

  static int get brotherEnterSignalMask =>
      BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherEnterSignalMask,
        defaultValue: Platform.isAndroid
            ? BrotherOrientationSignalMask.proposedSystem
            : 0,
      );

  static int get brotherEnterSignalRequired => BrotherOrientationConfig.storage
      .read(OrientationKeys.brotherEnterSignalRequired, defaultValue: 1);

  static int get brotherEnterTargetMask =>
      BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherEnterTargetMask,
        defaultValue: BrotherTriggerTargetMask.allLandscape,
      );

  static int get brotherExitSignalMask => BrotherOrientationConfig.storage.read(
    OrientationKeys.brotherExitSignalMask,
    defaultValue: Platform.isAndroid
        ? BrotherOrientationSignalMask.proposedSystem
        : 0,
  );

  static int get brotherExitSignalRequired => BrotherOrientationConfig.storage
      .read(OrientationKeys.brotherExitSignalRequired, defaultValue: 1);

  static int get brotherExitTargetMask => BrotherOrientationConfig.storage.read(
    OrientationKeys.brotherExitTargetMask,
    defaultValue: BrotherTriggerTargetMask.allPortrait,
  );

  static int get brotherFullscreenEnterOverrideMask =>
      BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherFullscreenEnterOverrideMask,
        defaultValue: 0,
      );

  static BrotherDirectionAction get brotherFullscreenManualEnter =>
      BrotherDirectionAction.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherFullscreenManualEnter,
        defaultValue: BrotherDirectionAction.video.index,
      )];

  static BrotherDirectionAction get brotherFullscreenOrientationEnter =>
      BrotherDirectionAction.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherFullscreenOrientationEnter,
        defaultValue: BrotherDirectionAction.triggerDirection.index,
      )];

  static BrotherPhaseConfig get brotherFullscreenPhase {
    final raw = BrotherOrientationConfig.storage.read(
      OrientationKeys.brotherFullscreenPhase,
    );
    return raw == null
        ? BrotherPhaseConfig.defaultFullscreen
        : BrotherPhaseConfig.fromStorage(raw);
  }

  static BrotherDirectionAction get brotherFullscreenPlaybackEnter =>
      BrotherDirectionAction.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherFullscreenPlaybackEnter,
        defaultValue: BrotherDirectionAction.video.index,
      )];

  static bool get brotherLandscapeEnter => BrotherOrientationConfig.storage
      .read(OrientationKeys.brotherLandscapeEnter, defaultValue: true);

  static int get brotherManualExitConfirmations => BrotherOrientationConfig
      .storage
      .read(OrientationKeys.brotherManualExitConfirmations, defaultValue: 0);

  static int get brotherManualExitSignalMask =>
      BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherManualExitSignalMask,
        defaultValue: BrotherOrientationSignalMask.window,
      );

  static int get brotherManualExitSignalRequired => BrotherOrientationConfig
      .storage
      .read(OrientationKeys.brotherManualExitSignalRequired, defaultValue: 0);

  static bool get brotherPortraitExit => BrotherOrientationConfig.storage.read(
    OrientationKeys.brotherPortraitExit,
    defaultValue: true,
  );

  static BrotherDirectionAction get brotherWindowedManualResume =>
      BrotherDirectionAction.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherWindowedManualResume,
        defaultValue: BrotherDirectionAction.keepCurrent.index,
      )];

  static BrotherDirectionAction get brotherWindowedOrientationResume =>
      BrotherDirectionAction.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherWindowedOrientationResume,
        defaultValue: BrotherDirectionAction.triggerDirection.index,
      )];

  static BrotherPhaseConfig get brotherWindowedPhase {
    final raw = BrotherOrientationConfig.storage.read(
      OrientationKeys.brotherWindowedPhase,
    );
    return raw == null
        ? BrotherPhaseConfig.defaultWindowed
        : BrotherPhaseConfig.fromStorage(raw);
  }

  static BrotherDirectionAction get brotherWindowedPlaybackResume =>
      BrotherDirectionAction.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.brotherWindowedPlaybackResume,
        defaultValue: BrotherDirectionAction.keepCurrent.index,
      )];

  static int get brotherWindowedResumeOverrideMask => BrotherOrientationConfig
      .storage
      .read(OrientationKeys.brotherWindowedResumeOverrideMask, defaultValue: 0);

  static bool get controlsLockOrientation => BrotherOrientationConfig.storage
      .read(OrientationKeys.controlsLockOrientation, defaultValue: true);

  static ExitOrientationMode get exitOrientationMode =>
      ExitOrientationMode.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.exitOrientationMode,
        defaultValue: ExitOrientationMode.restoreApp.index,
      )];

  static int get finalDirectionMask => BrotherOrientationConfig.storage.read(
    OrientationKeys.finalDirectionMask,
    defaultValue: 0,
  );

  static FullScreenAllowedOrientation get fullScreenAllowedOrientation =>
      FullScreenAllowedOrientation.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.fullScreenAllowedOrientation,
        defaultValue: FullScreenAllowedOrientation.all.index,
      )];

  static FullScreenMode get fullScreenMode {
    final int? index = BrotherOrientationConfig.storage.read(
      OrientationKeys.fullScreenMode,
    );
    if (index == null) {
      return horizontalScreen && BrotherOrientationConfig.isTablet
          ? FullScreenMode.none
          : FullScreenMode.auto;
    }
    return FullScreenMode.values[index];
  }

  static FullScreenRotationSource get fullScreenRotationSource =>
      FullScreenRotationSource.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.fullScreenRotationSource,
        defaultValue: FullScreenRotationSource.followWindowed.index,
      )];

  static bool get gravityFollowSystemLock => BrotherOrientationConfig.storage
      .read(OrientationKeys.gravityFollowSystemLock, defaultValue: true);

  static int get hideNavBarMode => BrotherOrientationConfig.storage.read(
    OrientationKeys.navBarMode,
    defaultValue: 0,
  );

  static bool get hideNavBar => hideNavBarMode != 0;

  static bool get hideStatusBar => BrotherOrientationConfig.storage.read(
    OrientationKeys.hideStatusBar,
    defaultValue: false,
  );

  // 默认压根不往存储写键，全平台 0 写盘；编译后进 OrientationPolicy.supportsProposedRotation 单布尔缓存，热路径一纳秒也不浪费。
  static bool get android14Plus => BrotherOrientationConfig.storage.read(
    OrientationKeys.android14Plus,
    defaultValue:
        Platform.isAndroid && BrotherOrientationConfig.androidSdkInt > 33,
  );

  static bool get androidHideCaptionBar => BrotherOrientationConfig.storage
      .read(OrientationKeys.androidHideCaptionBar, defaultValue: false);

  static int get androidSystemBarsBehavior => BrotherOrientationConfig.storage
      .read(OrientationKeys.androidSystemBarsBehavior, defaultValue: 1);

  static int get androidCutoutMode => BrotherOrientationConfig.storage.read(
    OrientationKeys.androidCutoutMode,
    defaultValue: 0,
  );

  static int get androidStatusBarContrast => BrotherOrientationConfig.storage
      .read(OrientationKeys.androidStatusBarContrast, defaultValue: 0);

  static int get androidNavBarContrast => BrotherOrientationConfig.storage.read(
    OrientationKeys.androidNavBarContrast,
    defaultValue: 0,
  );

  static bool get manualVirtualLock => BrotherOrientationConfig.storage.read(
    OrientationKeys.manualVirtualLock,
    defaultValue: false,
  );

  static int get manualExitVetoUnlockMask =>
      BrotherOrientationConfig.storage.read(
        OrientationKeys.manualExitVetoUnlockMask,
        defaultValue: ManualExitVetoUnlockMask.defaultMask,
      );

  static bool get horizontalScreen =>
      (BrotherOrientationConfig.storage.read(OrientationKeys.horizontalScreen)
          as bool?) ??
      BrotherOrientationConfig.isTablet;

  static OrientationFullscreenTrigger get orientationFullscreenTrigger =>
      OrientationFullscreenTrigger.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.orientationFullscreenTrigger,
        defaultValue: OrientationFullscreenTrigger.off.index,
      )];

  static int get orientationOverlay => BrotherOrientationConfig.storage.read(
    OrientationKeys.orientationOverlay,
    defaultValue: 0,
  );

  static OrientationPolicyMode get orientationPolicyMode =>
      OrientationPolicyMode.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.orientationPolicyMode,
        defaultValue: OrientationPolicyMode.simple.index,
      )];

  static OrientationTriggerSource get orientationTriggerSource =>
      OrientationTriggerSource.values[BrotherOrientationConfig.storage.read(
        OrientationKeys.orientationTriggerSource,
        defaultValue: OrientationTriggerSource.system.index,
      )];

  static bool get removeSafeAreaLandscape => BrotherOrientationConfig.storage
      .read(OrientationKeys.removeSafeAreaLandscape, defaultValue: false);

  static bool get removeSafeAreaPortrait => BrotherOrientationConfig.storage
      .read(OrientationKeys.removeSafeAreaPortrait, defaultValue: false);
}
