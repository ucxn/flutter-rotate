import 'dart:async' show StreamSubscription, Timer;
import 'dart:io' show Platform;
import 'dart:ui' show AppLifecycleState, Brightness;

import 'package:bro_rotate/src/bed_overlay.dart';
import 'package:bro_rotate/src/fullscreen_mode.dart';
import 'package:bro_rotate/src/ios_orientation.dart';
import 'package:bro_rotate/src/orientation_mode.dart';
import 'package:bro_rotate/src/orientation_platform.dart';
import 'package:bro_rotate/src/orientation_storage.dart';
import 'package:bro_rotate/src/orientation_system.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter/widgets.dart'
    show WidgetsBinding, WidgetsBindingObserver;

final class OrientationPlan {
  const OrientationPlan({
    required this.appInitial,
    required this.appRotation,
    required this.windowedRotation,
    required this.manualEntry,
    required this.autoEntry,
    required this.orientationEntry,
    required this.fullScreenRotationSource,
    required this.fullScreenAllowed,
    required this.gravityFollowSystemLock,
    required this.triggerEnter,
    required this.triggerExit,
    required this.enterTriggerSource,
    required this.exitTriggerSource,
    required this.triggerContent,
    required this.angleDegrees,
    required this.autoExitCauses,
    required this.manualExitConfirmations,
    required this.exitMode,
    required this.controlsLockOrientation,
    required this.finalDirectionMask,
    required this.systemAutoRotate,
  });
  // 哥哥科技 版权所有 爱哥哥，也有个可爱的弟弟； https://github.com/ucxn/Bili.Libre.Speed
  final AppInitialOrientation appInitial;
  final AppRotationMode appRotation;
  final WindowedPlayerRotationMode windowedRotation;
  final EntryOrientationPolicy manualEntry;
  final EntryOrientationPolicy autoEntry;
  final EntryOrientationPolicy orientationEntry;
  final FullScreenRotationSource fullScreenRotationSource;
  final FullScreenAllowedOrientation fullScreenAllowed;
  final bool gravityFollowSystemLock;
  final bool triggerEnter;
  final bool triggerExit;
  final OrientationTriggerSource enterTriggerSource;
  final OrientationTriggerSource exitTriggerSource;
  final OrientationTriggerContent triggerContent;
  final int angleDegrees;
  final int autoExitCauses;
  final int manualExitConfirmations;
  final ExitOrientationMode exitMode;
  final bool controlsLockOrientation;
  final int finalDirectionMask;
  final bool systemAutoRotate;

  int get effectiveFinalMask =>
      finalDirectionMask == 0 || finalDirectionMask == OrientationMask.all
      ? OrientationMask.all
      : finalDirectionMask;

  bool get gravityAllowed => !gravityFollowSystemLock || systemAutoRotate;

  bool sourceUsesGravity(OrientationTriggerSource source) =>
      source != OrientationTriggerSource.system;

  bool sourceUsesSystem(OrientationTriggerSource source) =>
      source != OrientationTriggerSource.appGravity;

  bool contentAllows(bool isVertical) => switch (triggerContent) {
    OrientationTriggerContent.all => true,
    OrientationTriggerContent.landscapeVideo => !isVertical,
    OrientationTriggerContent.portraitVideo => isVertical,
  };

  bool exitAllowsCause(FullscreenEntryCause cause) =>
      autoExitCauses & FullscreenEntryCauseMask.of(cause) != 0;

  bool get manualExitConfirmationEnabled =>
      manualExitConfirmations > 0 &&
      triggerExit &&
      exitAllowsCause(FullscreenEntryCause.manual);

  EntryOrientationPolicy entryForCause(FullscreenEntryCause cause) =>
      switch (cause) {
        FullscreenEntryCause.manual => manualEntry,
        FullscreenEntryCause.playbackAuto => autoEntry,
        FullscreenEntryCause.orientation => orientationEntry,
      };

  int filterMask(int mask) => mask & effectiveFinalMask;
}

final class BrotherOrientationPlan {
  const BrotherOrientationPlan({
    required this.app,
    required this.windowed,
    required this.fullscreen,
    required this.fullscreenEnterOverrideMask,
    required this.fullscreenManualEnter,
    required this.fullscreenPlaybackEnter,
    required this.fullscreenOrientationEnter,
    required this.windowedResumeOverrideMask,
    required this.windowedManualResume,
    required this.windowedPlaybackResume,
    required this.windowedOrientationResume,
    required this.enterTargetMask,
    required this.exitTargetMask,
    required this.enterSignalMask,
    required this.enterSignalRequired,
    required this.exitSignalMask,
    required this.exitSignalRequired,
    required this.manualExitSignalMask,
    required this.manualExitSignalRequired,
    required this.autoExitCauses,
    required this.manualExitConfirmations,
    required this.controlsLockOrientation,
    required this.finalDirectionMask,
    required this.systemAutoRotate,
  });

  final BrotherPhaseConfig app;
  final BrotherPhaseConfig windowed;
  final BrotherPhaseConfig fullscreen;
  final int fullscreenEnterOverrideMask;
  final BrotherDirectionAction fullscreenManualEnter;
  final BrotherDirectionAction fullscreenPlaybackEnter;
  final BrotherDirectionAction fullscreenOrientationEnter;
  final int windowedResumeOverrideMask;
  final BrotherDirectionAction windowedManualResume;
  final BrotherDirectionAction windowedPlaybackResume;
  final BrotherDirectionAction windowedOrientationResume;
  final int enterTargetMask;
  final int exitTargetMask;
  final int enterSignalMask;
  final int enterSignalRequired;
  final int exitSignalMask;
  final int exitSignalRequired;
  final int manualExitSignalMask;
  final int manualExitSignalRequired;
  final int autoExitCauses;
  final int manualExitConfirmations;
  final bool controlsLockOrientation;
  final int finalDirectionMask;
  final bool systemAutoRotate;

  int get effectiveFinalMask =>
      finalDirectionMask == 0 || finalDirectionMask == OrientationMask.all
      ? OrientationMask.all
      : finalDirectionMask;

  BrotherPhaseConfig phase(BrotherOrientationPhase phase) => switch (phase) {
    BrotherOrientationPhase.app => app,
    BrotherOrientationPhase.windowed => windowed,
    BrotherOrientationPhase.fullscreen => fullscreen,
  };

  BrotherDirectionAction fullscreenEntryFor(FullscreenEntryCause cause) {
    if (fullscreenEnterOverrideMask & FullscreenEntryCauseMask.of(cause) == 0) {
      return fullscreen.enterAction;
    }
    return switch (cause) {
      FullscreenEntryCause.manual => fullscreenManualEnter,
      FullscreenEntryCause.playbackAuto => fullscreenPlaybackEnter,
      FullscreenEntryCause.orientation => fullscreenOrientationEnter,
    };
  }

  BrotherDirectionAction windowedResumeFor(FullscreenExitCause cause) {
    if (windowedResumeOverrideMask & FullscreenExitCauseMask.of(cause) == 0) {
      return windowed.resumeAction;
    }
    return switch (cause) {
      FullscreenExitCause.manual => windowedManualResume,
      FullscreenExitCause.playbackAuto => windowedPlaybackResume,
      FullscreenExitCause.orientation => windowedOrientationResume,
    };
  }

  bool get enterTriggerEnabled => enterTargetMask != 0;

  bool get exitTriggerEnabled => exitTargetMask != 0;

  int enterAxisBits(bool isVertical) =>
      (enterTargetMask >> (isVertical ? 2 : 0)) & 3;

  int exitAxisBits(bool isVertical) =>
      (exitTargetMask >> (isVertical ? 2 : 0)) & 3;

  bool exitAllowsEntryCause(FullscreenEntryCause cause) =>
      autoExitCauses & FullscreenEntryCauseMask.of(cause) != 0;

  int filterMask(int mask) => mask & effectiveFinalMask;
}

final class BrotherAppLatchInterpretation {
  const BrotherAppLatchInterpretation({
    required this.enabled,
    required this.edgeTriggered,
    required this.targetMask,
    required this.targetPhase,
  });

  final bool enabled;
  final bool edgeTriggered;
  final int targetMask;
  final BrotherPhaseConfig targetPhase;
}

abstract final class OrientationPolicy {
  static OrientationPlan _plan = const OrientationPlan(
    appInitial: AppInitialOrientation.system,
    appRotation: AppRotationMode.followSystem,
    windowedRotation: WindowedPlayerRotationMode.inheritApp,
    manualEntry: EntryOrientationPolicy.video,
    autoEntry: EntryOrientationPolicy.video,
    orientationEntry: EntryOrientationPolicy.video,
    fullScreenRotationSource: FullScreenRotationSource.followSystem,
    fullScreenAllowed: FullScreenAllowedOrientation.all,
    gravityFollowSystemLock: true,
    triggerEnter: false,
    triggerExit: false,
    enterTriggerSource: OrientationTriggerSource.system,
    exitTriggerSource: OrientationTriggerSource.system,
    triggerContent: OrientationTriggerContent.all,
    angleDegrees: 30,
    autoExitCauses: FullscreenEntryCauseMask.all,
    manualExitConfirmations: 1,
    exitMode: ExitOrientationMode.restoreApp,
    controlsLockOrientation: true,
    finalDirectionMask: 0,
    systemAutoRotate: true,
  );

  static int _startupDirectionBit = OrientationMask.portraitUp;
  static int _startupLogicalDirectionBit = OrientationMask.portraitUp;
  static final _finalGuard = _FinalOrientationGuard();
  static final _brotherGuard = _BrotherOrientationGuard();
  static final _brotherAppRuntimeLatch = _BrotherAppRuntimeLatch();
  static final _brotherAppProposedRuntime = _BrotherAppProposedRuntime();
  static bool _brotherAppPhaseActive = false;
  static int compileSeq = 0;
  static bool _brotherEnabled = false;
  static bool _supportsProposedRotation = false;
  static bool get supportsProposedRotation => _supportsProposedRotation;
  static BrotherOrientationPlan _brotherPlan = const BrotherOrientationPlan(
    app: BrotherPhaseConfig(
      enterAction: BrotherDirectionAction.systemCurrent,
      resumeAction: BrotherDirectionAction.keepCurrent,
      runtimeMode: BrotherRuntimeMode.unspecified,
      runtimeActivation: BrotherRuntimeActivation.immediate,
      allowedBasis: BrotherAllowedBasis.fixed,
      allowedMask: OrientationMask.all,
      gravityFollowSystemLock: true,
      angleDegrees: 30,
    ),
    windowed: BrotherPhaseConfig(
      enterAction: BrotherDirectionAction.keepCurrent,
      resumeAction: BrotherDirectionAction.keepCurrent,
      runtimeMode: BrotherRuntimeMode.inheritRequest,
      runtimeActivation: BrotherRuntimeActivation.immediate,
      allowedBasis: BrotherAllowedBasis.fixed,
      allowedMask: OrientationMask.all,
      gravityFollowSystemLock: true,
      angleDegrees: 30,
    ),
    fullscreen: BrotherPhaseConfig(
      enterAction: BrotherDirectionAction.video,
      resumeAction: BrotherDirectionAction.keepCurrent,
      runtimeMode: BrotherRuntimeMode.locked,
      runtimeActivation: BrotherRuntimeActivation.immediate,
      allowedBasis: BrotherAllowedBasis.fixed,
      allowedMask: OrientationMask.all,
      gravityFollowSystemLock: true,
      angleDegrees: 30,
    ),
    fullscreenEnterOverrideMask: FullscreenEntryCauseMask.all,
    fullscreenManualEnter: BrotherDirectionAction.video,
    fullscreenPlaybackEnter: BrotherDirectionAction.video,
    fullscreenOrientationEnter: BrotherDirectionAction.triggerDirection,
    windowedResumeOverrideMask: 0,
    windowedManualResume: BrotherDirectionAction.keepCurrent,
    windowedPlaybackResume: BrotherDirectionAction.keepCurrent,
    windowedOrientationResume: BrotherDirectionAction.triggerDirection,
    enterTargetMask: 0,
    exitTargetMask: 0,
    enterSignalMask: BrotherOrientationSignalMask.window,
    enterSignalRequired: 1,
    exitSignalMask: BrotherOrientationSignalMask.window,
    exitSignalRequired: 1,
    manualExitSignalMask: BrotherOrientationSignalMask.proposedSystem,
    manualExitSignalRequired: 1,
    autoExitCauses: FullscreenEntryCauseMask.orientation,
    manualExitConfirmations: 0,
    controlsLockOrientation: true,
    finalDirectionMask: 0,
    systemAutoRotate: true,
  );

  static final _bedMode = _BedMode();

  static const int presetSlotCount = _BedMode.slotCount;
  static int get activePresetSlot => _bedMode.activeSlot;
  static int get scheduledPresetSlot => _bedMode.scheduledSlot;
  static int? get editingPresetSlot => _bedMode.editingSlot;

  static Future<void> selectPresetSlot(int slot) async {
    if (OrientationPref.bedMode == 3 || OrientationPref.bedMode == 4) {
      _bedMode.editingSlot = slot;
    } else {
      await _bedMode._swapToSlot(slot);
    }
    await compile();
    await restoreApp();
  }

  static Future<void> setEditingPresetSlot(int? slot) async {
    _bedMode.editingSlot = slot;
    await compile();
    await restoreApp();
  }

  static Future<void> copyPresetSlotToActive(int sourceSlot) async {
    await _bedMode.copySlotToActive(sourceSlot);
    await compile();
    await restoreApp();
  }

  // UX 实验室本来就是给小白准备的逃生舱，真有人同时玩被窝自动切槽又跑去点实验室，
  // 写完先在内存里临时占住当前槽位让它生效；没写死在存储里，重进设置页、点两下被窝时段或重启就恢复了，别小题大做。
  static Future<void> prepareCleanPresetSlot(int slot) async {
    if (OrientationPref.bedMode == 3 || OrientationPref.bedMode == 4) {
      _bedMode.editingSlot = slot;
    }
    await _bedMode.prepareCleanSlot(slot);
  }

  static Future<void> resetPresetSlotToDefaults(int slot) async {
    await prepareCleanPresetSlot(slot);
    await compile();
    await applyStartup();
  }

  static int _manualExitVetoUnlockMask = ManualExitVetoUnlockMask.defaultMask;

  static OrientationPlan get plan => _plan;
  static BrotherOrientationPlan get brotherPlan => _brotherPlan;
  static bool get isBrotherTech => _brotherEnabled;
  static int get manualExitVetoUnlockMask => _manualExitVetoUnlockMask;
  static int get finalDirectionMask => isBrotherTech
      ? _brotherPlan.finalDirectionMask
      : _plan.finalDirectionMask;
  static int get effectiveFinalMask =>
      finalDirectionMask == 0 || finalDirectionMask == OrientationMask.all
      ? OrientationMask.all
      : finalDirectionMask;

  static void setStartupDirection(int directionBit) {
    _startupDirectionBit = directionBit;
  }

  static Future<void> applyDirection(int directionBit) async {
    if (directionBit & effectiveFinalMask == 0) return;
    await _applyDirectionBit(directionBit);
  }

  static Future<void> initialize() async {
    await compile();
    if (isBrotherTech) {
      _startupLogicalDirectionBit = _startupDirectionBit =
          await OrientationPlatform.currentOrientationBit() ??
          _currentWindowAxisBit();
      return;
    }
    if (_plan.appInitial == AppInitialOrientation.system &&
        _plan.appRotation == AppRotationMode.lockInitial) {
      _startupDirectionBit =
          await OrientationPlatform.currentOrientationBit() ??
          _currentWindowAxisBit();
    }
  }

  static int _currentWindowAxisBit() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return OrientationMask.portraitUp;
    final size = views.first.physicalSize;
    return size.width > size.height
        ? OrientationMask.landscapeLeft
        : OrientationMask.portraitUp;
  }

  static EntryOrientationPolicy _simpleEntry(FullScreenMode mode) =>
      switch (mode) {
        FullScreenMode.none ||
        FullScreenMode.gravity => EntryOrientationPolicy.keepCurrent,
        FullScreenMode.vertical => EntryOrientationPolicy.portrait,
        FullScreenMode.horizontal => EntryOrientationPolicy.landscape,
        FullScreenMode.auto => EntryOrientationPolicy.video,
        FullScreenMode.ratio => EntryOrientationPolicy.ratio,
      };

  static Future<void> compile() async {
    await _bedMode.configure();
    await _compileBody();
  }

  static Future<void> _compileBody() async {
    compileSeq++;
    _supportsProposedRotation = OrientationPref.android14Plus || Platform.isIOS;
    _manualExitVetoUnlockMask = OrientationPref.manualExitVetoUnlockMask;
    BedOverlay.sync(OrientationPref.orientationOverlay);
    applySystemBarPreferences();
    _brotherAppRuntimeLatch.clear();
    _brotherAppProposedRuntime.clear();
    final mode = OrientationPref.orientationPolicyMode;
    _brotherEnabled = mode == OrientationPolicyMode.brotherTech;
    if (_brotherEnabled) {
      await _compileBrotherTech();
      _finalGuard.update();
      return;
    }
    _brotherAppPhaseActive = false;
    _brotherGuard.update(0);
    final advanced = mode == OrientationPolicyMode.advanced;

    final appRotation = advanced
        ? OrientationPref.advancedAppRotationMode
        : OrientationPref.appRotationMode;
    final windowedRotation = advanced
        ? OrientationPref.advancedWindowedPlayerRotationMode
        : OrientationPref.windowedPlayerRotationMode;
    final simpleEntry = advanced
        ? null
        : _simpleEntry(OrientationPref.fullScreenMode);
    final rawFullScreenRotationSource = advanced
        ? OrientationPref.advancedFullScreenRotationSource
        : OrientationPref.fullScreenRotationSource;
    final fullScreenRotationSource =
        rawFullScreenRotationSource == FullScreenRotationSource.followWindowed
        ? switch (windowedRotation) {
            WindowedPlayerRotationMode.alwaysAuto =>
              FullScreenRotationSource.alwaysAuto,
            WindowedPlayerRotationMode.followSystem =>
              FullScreenRotationSource.followSystem,
            WindowedPlayerRotationMode.keepCurrent =>
              FullScreenRotationSource.keepCurrent,
            WindowedPlayerRotationMode.inheritApp => switch (appRotation) {
              AppRotationMode.alwaysAuto => FullScreenRotationSource.alwaysAuto,
              AppRotationMode.followSystem =>
                FullScreenRotationSource.followSystem,
              AppRotationMode.lockInitial =>
                FullScreenRotationSource.keepCurrent,
            },
          }
        : rawFullScreenRotationSource;
    final fullScreenAllowed = advanced
        ? OrientationPref.advancedFullScreenAllowedOrientation
        : OrientationPref.fullScreenAllowedOrientation;
    final gravityFollowSystemLock =
        OrientationPlatform.virtualLock ||
        (advanced
            ? OrientationPref.advancedGravityFollowSystemLock
            : OrientationPref.gravityFollowSystemLock);
    final simpleTrigger = advanced
        ? null
        : OrientationPref.orientationFullscreenTrigger;
    final triggerEnter = advanced
        ? OrientationPref.advancedLandscapeEnter
        : simpleTrigger == OrientationFullscreenTrigger.landscapeEnter ||
              simpleTrigger == OrientationFullscreenTrigger.both;
    final triggerExit = advanced
        ? OrientationPref.advancedPortraitExit
        : simpleTrigger == OrientationFullscreenTrigger.portraitExit ||
              simpleTrigger == OrientationFullscreenTrigger.both;
    final enterTriggerSource = advanced
        ? OrientationPref.advancedEnterTriggerSource
        : OrientationPref.orientationTriggerSource;
    final exitTriggerSource = advanced
        ? OrientationPref.advancedExitTriggerSource
        : OrientationPref.orientationTriggerSource;
    final autoExitCauses = advanced
        ? OrientationPref.advancedAutoExitCauses
        : FullscreenEntryCauseMask.all;

    _plan = OrientationPlan(
      appInitial: advanced
          ? OrientationPref.advancedAppInitialOrientation
          : OrientationPref.appInitialOrientation,
      appRotation: appRotation,
      windowedRotation: windowedRotation,
      manualEntry: advanced
          ? OrientationPref.advancedManualEntryOrientation
          : simpleEntry!,
      autoEntry: advanced
          ? OrientationPref.advancedAutoEntryOrientation
          : simpleEntry!,
      orientationEntry: advanced
          ? OrientationPref.advancedOrientationEntryOrientation
          : simpleEntry!,
      fullScreenRotationSource: fullScreenRotationSource,
      fullScreenAllowed: fullScreenAllowed,
      gravityFollowSystemLock: gravityFollowSystemLock,
      triggerEnter: triggerEnter,
      triggerExit: triggerExit,
      enterTriggerSource: enterTriggerSource,
      exitTriggerSource: exitTriggerSource,
      triggerContent: advanced
          ? OrientationPref.advancedTriggerContent
          : OrientationTriggerContent.all,
      angleDegrees: advanced
          ? OrientationPref.advancedAngleDegrees
          : OrientationPref.angleDegrees,
      autoExitCauses: autoExitCauses,
      manualExitConfirmations: advanced
          ? OrientationPref.advancedManualExitConfirmations
          : 1,
      exitMode: advanced
          ? OrientationPref.advancedExitOrientationMode
          : OrientationPref.exitOrientationMode,
      controlsLockOrientation: OrientationPref.controlsLockOrientation,
      finalDirectionMask: OrientationPref.finalDirectionMask,
      systemAutoRotate:
          gravityFollowSystemLock &&
              (triggerEnter &&
                      enterTriggerSource != OrientationTriggerSource.system ||
                  triggerExit &&
                      autoExitCauses != 0 &&
                      exitTriggerSource != OrientationTriggerSource.system ||
                  fullScreenRotationSource ==
                          FullScreenRotationSource.appGravity &&
                      fullScreenAllowed !=
                          FullScreenAllowedOrientation.entryExact) &&
              (Platform.isAndroid || Platform.isIOS)
          ? await OrientationPlatform.systemAutoRotate()
          : true,
    );
    _finalGuard.update();
  }

  static Future<void> _compileBrotherTech() async {
    BrotherPhaseConfig resolvePhase(BrotherPhaseConfig base) =>
        OrientationPlatform.virtualLock
        ? base.copyWith(gravityFollowSystemLock: true)
        : base;

    final app = resolvePhase(OrientationPref.brotherAppPhase);
    final windowed = resolvePhase(OrientationPref.brotherWindowedPhase);
    final fullscreen = resolvePhase(OrientationPref.brotherFullscreenPhase);
    bool usesGravity(BrotherPhaseConfig phase, {required bool appPhase}) =>
        !appPhase &&
        (phase.runtimeMode == BrotherRuntimeMode.appGravity ||
            phase.resumePortraitRuntimeMode == BrotherRuntimeMode.appGravity ||
            phase.resumeLandscapeRuntimeMode == BrotherRuntimeMode.appGravity);
    bool usesProposed(BrotherPhaseConfig phase, {required bool appPhase}) =>
        phase.runtimeMode == BrotherRuntimeMode.proposedSystem ||
        phase.resumePortraitRuntimeMode == BrotherRuntimeMode.proposedSystem ||
        phase.resumeLandscapeRuntimeMode == BrotherRuntimeMode.proposedSystem ||
        (appPhase &&
            phase.runtimeLatchAxis != BrotherRuntimeLatchAxis.off &&
            phase.runtimeLatchMode == BrotherRuntimeMode.proposedSystem);
    bool usesDelayedFollowSystem(BrotherPhaseConfig phase) =>
        phase.runtimeActivation == BrotherRuntimeActivation.afterSourceChange &&
        (phase.runtimeMode == BrotherRuntimeMode.followSystemAllowed ||
            phase.resumePortraitRuntimeMode ==
                BrotherRuntimeMode.followSystemAllowed ||
            phase.resumeLandscapeRuntimeMode ==
                BrotherRuntimeMode.followSystemAllowed);
    final enterTargetMask = OrientationPref.brotherLandscapeEnter
        ? OrientationPref.brotherEnterTargetMask & BrotherTriggerTargetMask.all
        : 0;
    final exitTargetMask = OrientationPref.brotherPortraitExit
        ? OrientationPref.brotherExitTargetMask & BrotherTriggerTargetMask.all
        : 0;
    final systemAutoRotate =
        (usesDelayedFollowSystem(windowed) ||
            usesDelayedFollowSystem(fullscreen) ||
            (usesProposed(app, appPhase: true) &&
                app.gravityFollowSystemLock) ||
            (usesProposed(windowed, appPhase: false) &&
                windowed.gravityFollowSystemLock) ||
            (usesProposed(fullscreen, appPhase: false) &&
                fullscreen.gravityFollowSystemLock) ||
            ((usesGravity(windowed, appPhase: false) ||
                    usesGravity(fullscreen, appPhase: false) ||
                    enterTargetMask != 0 &&
                        OrientationPref.brotherEnterSignalMask &
                                BrotherOrientationSignalMask.appGravity !=
                            0 ||
                    exitTargetMask != 0 &&
                        OrientationPref.brotherExitSignalMask &
                                BrotherOrientationSignalMask.appGravity !=
                            0 ||
                    exitTargetMask != 0 &&
                        OrientationPref.brotherManualExitConfirmations > 0 &&
                        OrientationPref.brotherManualExitSignalMask &
                                BrotherOrientationSignalMask.appGravity !=
                            0) &&
                (windowed.gravityFollowSystemLock ||
                    fullscreen.gravityFollowSystemLock)))
        ? await OrientationPlatform.systemAutoRotate()
        : true;

    _brotherPlan = BrotherOrientationPlan(
      app: app,
      windowed: windowed,
      fullscreen: fullscreen,
      fullscreenEnterOverrideMask:
          OrientationPref.brotherFullscreenEnterOverrideMask,
      fullscreenManualEnter: OrientationPref.brotherFullscreenManualEnter,
      fullscreenPlaybackEnter: OrientationPref.brotherFullscreenPlaybackEnter,
      fullscreenOrientationEnter:
          OrientationPref.brotherFullscreenOrientationEnter,
      windowedResumeOverrideMask:
          OrientationPref.brotherWindowedResumeOverrideMask,
      windowedManualResume: OrientationPref.brotherWindowedManualResume,
      windowedPlaybackResume: OrientationPref.brotherWindowedPlaybackResume,
      windowedOrientationResume:
          OrientationPref.brotherWindowedOrientationResume,
      enterTargetMask: enterTargetMask,
      exitTargetMask: exitTargetMask,
      enterSignalMask:
          OrientationPref.brotherEnterSignalMask &
          BrotherOrientationSignalMask.all,
      enterSignalRequired: OrientationPref.brotherEnterSignalRequired,
      exitSignalMask:
          OrientationPref.brotherExitSignalMask &
          BrotherOrientationSignalMask.all,
      exitSignalRequired: OrientationPref.brotherExitSignalRequired,
      manualExitSignalMask:
          OrientationPref.brotherManualExitSignalMask &
          BrotherOrientationSignalMask.all,
      manualExitSignalRequired: OrientationPref.brotherManualExitSignalRequired,
      autoExitCauses: OrientationPref.brotherAutoExitCauses,
      manualExitConfirmations: OrientationPref.brotherManualExitConfirmations,
      controlsLockOrientation: OrientationPref.controlsLockOrientation,
      finalDirectionMask: OrientationPref.finalDirectionMask,
      systemAutoRotate: systemAutoRotate,
    );
  }

  static int orientationBit(DeviceOrientation orientation) =>
      switch (orientation) {
        DeviceOrientation.portraitUp => OrientationMask.portraitUp,
        DeviceOrientation.portraitDown => OrientationMask.portraitDown,
        DeviceOrientation.landscapeLeft => OrientationMask.landscapeLeft,
        DeviceOrientation.landscapeRight => OrientationMask.landscapeRight,
      };

  static Future<void> applyStartup() async {
    if (isBrotherTech) {
      await applyBrotherApp(resume: false);
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        _startupLogicalDirectionBit =
            await OrientationPlatform.currentOrientationBit() ??
            _currentWindowAxisBit();
      });
      return;
    }
    final plan = _plan;
    if (plan.appInitial == AppInitialOrientation.system) {
      if (plan.appRotation == AppRotationMode.lockInitial) {
        await _applyDirectionBit(_startupDirectionBit);
      } else {
        await applyAppRuntime();
      }
      return;
    }

    final mask = plan.filterMask(switch (plan.appInitial) {
      AppInitialOrientation.system => 0,
      AppInitialOrientation.portrait => OrientationMask.portrait,
      AppInitialOrientation.landscape => OrientationMask.landscape,
      AppInitialOrientation.portraitUp => OrientationMask.portraitUp,
      AppInitialOrientation.portraitDown => OrientationMask.portraitDown,
      AppInitialOrientation.landscapeLeft => OrientationMask.landscapeLeft,
      AppInitialOrientation.landscapeRight => OrientationMask.landscapeRight,
    });
    if (mask != 0) {
      _startupDirectionBit = switch (plan.appInitial) {
        AppInitialOrientation.portrait =>
          mask == OrientationMask.portraitDown
              ? OrientationMask.portraitDown
              : OrientationMask.portraitUp,
        AppInitialOrientation.landscape =>
          mask == OrientationMask.landscapeRight
              ? OrientationMask.landscapeRight
              : OrientationMask.landscapeLeft,
        _ => mask & -mask,
      };
      await _applyDirectionBit(_startupDirectionBit);
    }
    if (plan.appRotation == AppRotationMode.lockInitial) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      applyAppRuntime();
    });
  }

  static Future<void> restoreApp() async {
    if (isBrotherTech) {
      await applyBrotherApp(resume: true);
      return;
    }
    if (_plan.appRotation == AppRotationMode.lockInitial) {
      await _applyDirectionBit(_startupDirectionBit);
    } else {
      await applyAppRuntime();
    }
  }

  static Future<void> applyBrotherApp({required bool resume}) async {
    _brotherAppPhaseActive = true;
    final phase = _brotherPlan.app;
    final resumeSourceDirectionBit = resume
        ? await OrientationPlatform.currentOrientationBit() ??
              _currentWindowAxisBit()
        : null;
    final entryDirectionBit = await applyBrotherDirectionAction(
      resume ? phase.resumeAction : phase.enterAction,
      currentDirectionBit: resumeSourceDirectionBit,
    );
    final runtimePhase = phase.effectiveForResume(
      resume: resume,
      directionBit: resumeSourceDirectionBit ?? entryDirectionBit,
    );
    final allowed = await resolveBrotherAllowedMask(
      phase,
      entryDirectionBit: entryDirectionBit,
    );
    setBrotherActiveAllowedMask(allowed, runtimePhase, appPhase: true);
    _brotherAppRuntimeLatch.arm(
      runtimePhase,
      allowedMask: allowed,
      initialDirectionBit: entryDirectionBit,
    );
    await applyBrotherRuntime(
      runtimePhase,
      allowedMask: allowed,
      appPhase: true,
    );
    // 状态命中的切换在进入时就已命中，不必等下一次转动
    _brotherAppRuntimeLatch.checkNow();
  }

  static void clearBrotherAppRuntimeLatch() {
    _brotherAppPhaseActive = false;
    _brotherAppRuntimeLatch.clear();
    _brotherAppProposedRuntime.clear();
  }

  static Future<int> resolveBrotherAllowedMask(
    BrotherPhaseConfig phase, {
    int? entryDirectionBit,
  }) async {
    return (switch (phase.allowedBasis) {
          BrotherAllowedBasis.fixed => phase.allowedMask,
          BrotherAllowedBasis.entryAxis => switch (entryDirectionBit ??
              await OrientationPlatform.currentOrientationBit() ??
              _currentWindowAxisBit()) {
            final bit when bit & OrientationMask.landscape != 0 =>
              OrientationMask.landscape,
            _ => OrientationMask.portrait,
          },
          BrotherAllowedBasis.entryExact =>
            entryDirectionBit ??
                await OrientationPlatform.currentOrientationBit() ??
                _currentWindowAxisBit(),
        }) &
        effectiveFinalMask;
  }

  static Future<int> applyBrotherDirectionAction(
    BrotherDirectionAction action, {
    bool? videoVertical,
    double? screenRatio,
    DeviceOrientation? triggerOrientation,
    DeviceOrientation? physicalOrientation,
    int? currentDirectionBit,
  }) async {
    var current = currentDirectionBit;
    final requested = switch (action) {
      BrotherDirectionAction.keepCurrent => 0,
      BrotherDirectionAction.systemCurrent =>
        current ??=
            await OrientationPlatform.currentOrientationBit() ??
            _currentWindowAxisBit(),
      BrotherDirectionAction.startupDirection => _startupDirectionBit,
      BrotherDirectionAction.startupLogicalDirection =>
        _startupLogicalDirectionBit,
      BrotherDirectionAction.video =>
        videoVertical == null
            ? 0
            : (videoVertical
                  ? OrientationMask.portrait
                  : OrientationMask.landscape),
      BrotherDirectionAction.ratio =>
        videoVertical == null || screenRatio == null
            ? 0
            : (videoVertical || screenRatio < 1.7777777777777777
                  ? OrientationMask.portrait
                  : OrientationMask.landscape),
      BrotherDirectionAction.portrait => OrientationMask.portrait,
      BrotherDirectionAction.landscape => OrientationMask.landscape,
      BrotherDirectionAction.portraitUp => OrientationMask.portraitUp,
      BrotherDirectionAction.portraitDown => OrientationMask.portraitDown,
      BrotherDirectionAction.landscapeLeft => OrientationMask.landscapeLeft,
      BrotherDirectionAction.landscapeRight => OrientationMask.landscapeRight,
      BrotherDirectionAction.triggerDirection =>
        triggerOrientation == null ? 0 : orientationBit(triggerOrientation),
    };
    if (requested == 0) {
      return current ??
          await OrientationPlatform.currentOrientationBit() ??
          _currentWindowAxisBit();
    }

    final filtered = requested & effectiveFinalMask;
    if (filtered == 0) {
      return current ??
          await OrientationPlatform.currentOrientationBit() ??
          _currentWindowAxisBit();
    }

    final int target;
    if (requested == OrientationMask.portrait ||
        requested == OrientationMask.landscape) {
      final physical = physicalOrientation == null
          ? 0
          : orientationBit(physicalOrientation);
      if (physical & filtered != 0) {
        target = physical;
      } else {
        current ??=
            await OrientationPlatform.currentOrientationBit() ??
            _currentWindowAxisBit();
        target = current & filtered != 0 ? current : filtered & -filtered;
      }
    } else {
      target = filtered & -filtered;
    }
    await _applyDirectionBit(target);
    return target;
  }

  static bool brotherRuntimeNeedsGuard(
    BrotherPhaseConfig phase,
    int allowedMask,
  ) {
    if (allowedMask < 1 || allowedMask == OrientationMask.all) return false;
    return switch (phase.runtimeMode) {
      BrotherRuntimeMode.appGravity ||
      BrotherRuntimeMode.proposedSystem ||
      BrotherRuntimeMode.locked => false,
      BrotherRuntimeMode.followSystemAllowed ||
      BrotherRuntimeMode.alwaysAutoAllowed ||
      BrotherRuntimeMode.systemGate =>
        !(allowedMask < 16 &&
            (_kNativeOrientationMaskBits & (1 << allowedMask)) != 0),
      _ => true,
    };
  }

  static BrotherAppLatchInterpretation interpretBrotherAppRuntimeLatch(
    BrotherPhaseConfig phase, {
    required int allowedMask,
  }) {
    final axis = phase.runtimeLatchAxis;
    final targetMode = phase.runtimeLatchMode;
    final targetMask = axis == BrotherRuntimeLatchAxis.off
        ? 0
        : axis.targetsLandscape
        ? OrientationMask.landscape
        : OrientationMask.portrait;
    return BrotherAppLatchInterpretation(
      enabled:
          allowedMask != 0 &&
          axis != BrotherRuntimeLatchAxis.off &&
          phase.runtimeMode != targetMode &&
          targetMode != BrotherRuntimeMode.appGravity,
      edgeTriggered: axis.edgeTriggered,
      targetMask: targetMask,
      targetPhase: phase.copyWith(
        runtimeMode: targetMode,
        runtimeLatchAxis: BrotherRuntimeLatchAxis.off,
      ),
    );
  }

  static void setBrotherActiveAllowedMask(
    int mask,
    BrotherPhaseConfig phase, {
    bool appPhase = false,
  }) {
    if (!_brotherEnabled) return;
    _brotherGuard.update(
      mask != 0 &&
              !(appPhase &&
                  phase.runtimeMode == BrotherRuntimeMode.appGravity) &&
              brotherRuntimeNeedsGuard(phase, mask)
          ? mask
          : 0,
    );
  }

  static Future<void> applyBrotherRuntime(
    BrotherPhaseConfig phase, {
    required int allowedMask,
    bool appPhase = false,
  }) async {
    if (appPhase) {
      _brotherAppProposedRuntime.clear();
    }
    if (allowedMask == 0) {
      await lockedMode();
      return;
    }
    if (appPhase && phase.runtimeMode == BrotherRuntimeMode.appGravity) {
      return;
    }
    switch (phase.runtimeMode) {
      case BrotherRuntimeMode.inheritRequest:
      case BrotherRuntimeMode.appGravity:
        return;
      case BrotherRuntimeMode.proposedSystem:
        if (!appPhase) return;
        if (phase.gravityFollowSystemLock && !_brotherPlan.systemAutoRotate) {
          await lockedMode();
          return;
        }
        _brotherAppProposedRuntime.arm(allowedMask);
        return;
      case BrotherRuntimeMode.followSystemAllowed:
        await applySystemPolicy(
          ignoreSystemLock: false,
          allowedMask: allowedMask,
          filterEnabled: allowedMask != OrientationMask.all,
        );
        return;
      case BrotherRuntimeMode.alwaysAutoAllowed:
        await applySystemPolicy(
          ignoreSystemLock: true,
          allowedMask: allowedMask,
          filterEnabled: allowedMask != OrientationMask.all,
        );
        return;
      case BrotherRuntimeMode.systemGate:
        if (await OrientationPlatform.systemAutoRotate()) {
          if (allowedMask == OrientationMask.all) {
            await fullSensorMode();
          } else {
            await applyAutoOrientationMask(allowedMask, ignoreSystemLock: true);
          }
        } else {
          await lockedMode();
        }
        return;
      default:
        if (Platform.isAndroid) {
          final request = switch (phase.runtimeMode) {
            BrotherRuntimeMode.unspecified =>
              AndroidRequestedOrientation.unspecified,
            BrotherRuntimeMode.landscape =>
              AndroidRequestedOrientation.landscape,
            BrotherRuntimeMode.portrait => AndroidRequestedOrientation.portrait,
            BrotherRuntimeMode.user => AndroidRequestedOrientation.user,
            BrotherRuntimeMode.behind => AndroidRequestedOrientation.behind,
            BrotherRuntimeMode.sensor => AndroidRequestedOrientation.sensor,
            BrotherRuntimeMode.noSensor => AndroidRequestedOrientation.noSensor,
            BrotherRuntimeMode.sensorLandscape =>
              AndroidRequestedOrientation.sensorLandscape,
            BrotherRuntimeMode.sensorPortrait =>
              AndroidRequestedOrientation.sensorPortrait,
            BrotherRuntimeMode.reverseLandscape =>
              AndroidRequestedOrientation.reverseLandscape,
            BrotherRuntimeMode.reversePortrait =>
              AndroidRequestedOrientation.reversePortrait,
            BrotherRuntimeMode.fullSensor =>
              AndroidRequestedOrientation.fullSensor,
            BrotherRuntimeMode.userLandscape =>
              AndroidRequestedOrientation.userLandscape,
            BrotherRuntimeMode.userPortrait =>
              AndroidRequestedOrientation.userPortrait,
            BrotherRuntimeMode.fullUser => AndroidRequestedOrientation.fullUser,
            BrotherRuntimeMode.locked => AndroidRequestedOrientation.locked,
            BrotherRuntimeMode.inheritRequest ||
            BrotherRuntimeMode.followSystemAllowed ||
            BrotherRuntimeMode.alwaysAutoAllowed ||
            BrotherRuntimeMode.systemGate ||
            BrotherRuntimeMode.appGravity ||
            BrotherRuntimeMode.proposedSystem => null,
          };
          if (request != null) await androidRequestedOrientationMode(request);
          return;
        }
        // iOS 没有对应原语的现成请求：按“方向范围 + 是否尊重旋转锁”翻译。
        final auto = switch (phase.runtimeMode) {
          BrotherRuntimeMode.user => (13, false),
          BrotherRuntimeMode.userLandscape => (
            OrientationMask.landscape,
            false,
          ),
          BrotherRuntimeMode.userPortrait => (OrientationMask.portrait, false),
          BrotherRuntimeMode.fullUser => (OrientationMask.all, false),
          BrotherRuntimeMode.sensor => (13, true),
          BrotherRuntimeMode.sensorLandscape => (
            OrientationMask.landscape,
            true,
          ),
          BrotherRuntimeMode.sensorPortrait => (OrientationMask.portrait, true),
          BrotherRuntimeMode.fullSensor => (OrientationMask.all, true),
          _ => null,
        };
        if (auto == null) {
          await applyIosBrotherRuntimeMode(phase.runtimeMode);
          return;
        }
        final (range, ignoreSystemLock) = auto;
        final mask = range & allowedMask;
        if (mask == 0) {
          await lockedMode();
          return;
        }
        await applySystemPolicy(
          ignoreSystemLock: ignoreSystemLock,
          allowedMask: mask,
          filterEnabled: mask != OrientationMask.all,
        );
    }
  }

  static Future<void> applyWindowedRuntime(
    WindowedPlayerRotationMode mode,
  ) async {
    switch (mode) {
      case WindowedPlayerRotationMode.inheritApp:
        await restoreApp();
      case WindowedPlayerRotationMode.keepCurrent:
        await lockedMode();
      case WindowedPlayerRotationMode.followSystem:
        await applySystemPolicy(
          ignoreSystemLock: false,
          allowedMask: _plan.effectiveFinalMask,
          filterEnabled:
              _plan.finalDirectionMask != 0 &&
              _plan.finalDirectionMask != OrientationMask.all,
        );
      case WindowedPlayerRotationMode.alwaysAuto:
        await applySystemPolicy(
          ignoreSystemLock: true,
          allowedMask: _plan.effectiveFinalMask,
          filterEnabled:
              _plan.finalDirectionMask != 0 &&
              _plan.finalDirectionMask != OrientationMask.all,
        );
    }
  }

  static Future<void> _applyDirectionBit(int bit) async {
    switch (bit) {
      case OrientationMask.portraitDown:
        await portraitDownMode();
      case OrientationMask.landscapeLeft:
        await landscapeLeftMode();
      case OrientationMask.landscapeRight:
        await landscapeRightMode();
      default:
        await portraitUpMode();
    }
  }

  static Future<void> applyAppRuntime() async {
    final plan = _plan;
    switch (plan.appRotation) {
      case AppRotationMode.lockInitial:
        return;
      case AppRotationMode.followSystem:
        await applySystemPolicy(
          ignoreSystemLock: false,
          allowedMask: plan.effectiveFinalMask,
          filterEnabled:
              plan.finalDirectionMask != 0 &&
              plan.finalDirectionMask != OrientationMask.all,
        );
      case AppRotationMode.alwaysAuto:
        await applySystemPolicy(
          ignoreSystemLock: true,
          allowedMask: plan.effectiveFinalMask,
          filterEnabled:
              plan.finalDirectionMask != 0 &&
              plan.finalDirectionMask != OrientationMask.all,
        );
    }
  }

  static Future<void> applySystemPolicy({
    required bool ignoreSystemLock,
    required int allowedMask,
    required bool filterEnabled,
  }) async {
    if (OrientationPlatform.virtualLock) {
      await lockedMode();
      return;
    }
    if (!filterEnabled) {
      if (ignoreSystemLock) {
        await fullSensorMode();
      } else {
        await followSystemMode();
      }
      return;
    }
    await applyAutoOrientationMask(
      allowedMask,
      ignoreSystemLock: ignoreSystemLock,
    );
  }
}

// 被窝模式：1/2 为原版按时段/深色强锁；3/4 为按时段/深浅自动切换槽位；支持 4 个自由配置槽位
final class _BedMode with WidgetsBindingObserver {
  static const int slotCount = 4;
  static final List<String> _presetKeys = [
    OrientationKeys.orientationOverlay,
    OrientationKeys.hideStatusBar,
    OrientationKeys.navBarMode,
    OrientationKeys.androidHideCaptionBar,
    OrientationKeys.androidSystemBarsBehavior,
    OrientationKeys.androidCutoutMode,
    OrientationKeys.androidStatusBarContrast,
    OrientationKeys.androidNavBarContrast,
    if (Platform.isIOS) ...IosOrientationKeys.presetKeys,
    OrientationKeys.horizontalScreen,
    OrientationKeys.removeSafeAreaPortrait,
    OrientationKeys.removeSafeAreaLandscape,
    OrientationKeys.controlsLockOrientation,
    OrientationKeys.finalDirectionMask,
    OrientationKeys.manualExitVetoUnlockMask,
    OrientationKeys.orientationPolicyMode,
    OrientationKeys.appInitialOrientation,
    OrientationKeys.appRotationMode,
    OrientationKeys.windowedPlayerRotationMode,
    OrientationKeys.fullScreenMode,
    OrientationKeys.fullScreenRotationSource,
    OrientationKeys.fullScreenAllowedOrientation,
    OrientationKeys.gravityFollowSystemLock,
    OrientationKeys.orientationFullscreenTrigger,
    OrientationKeys.orientationTriggerSource,
    OrientationKeys.angleDegrees,
    OrientationKeys.exitOrientationMode,
    OrientationKeys.advancedAppInitialOrientation,
    OrientationKeys.advancedAppRotationMode,
    OrientationKeys.advancedWindowedPlayerRotationMode,
    OrientationKeys.advancedManualEntryOrientation,
    OrientationKeys.advancedAutoEntryOrientation,
    OrientationKeys.advancedOrientationEntryOrientation,
    OrientationKeys.advancedFullScreenRotationSource,
    OrientationKeys.advancedFullScreenAllowedOrientation,
    OrientationKeys.advancedGravityFollowSystemLock,
    OrientationKeys.advancedLandscapeEnter,
    OrientationKeys.advancedPortraitExit,
    OrientationKeys.advancedEnterTriggerSource,
    OrientationKeys.advancedExitTriggerSource,
    OrientationKeys.advancedTriggerContent,
    OrientationKeys.advancedAngleDegrees,
    OrientationKeys.advancedAutoExitCauses,
    OrientationKeys.advancedManualExitConfirmations,
    OrientationKeys.advancedExitOrientationMode,
    OrientationKeys.brotherAppPhase,
    OrientationKeys.brotherWindowedPhase,
    OrientationKeys.brotherFullscreenPhase,
    OrientationKeys.brotherWindowedResumeOverrideMask,
    OrientationKeys.brotherWindowedManualResume,
    OrientationKeys.brotherWindowedOrientationResume,
    OrientationKeys.brotherWindowedPlaybackResume,
    OrientationKeys.brotherFullscreenEnterOverrideMask,
    OrientationKeys.brotherFullscreenManualEnter,
    OrientationKeys.brotherFullscreenOrientationEnter,
    OrientationKeys.brotherFullscreenPlaybackEnter,
    OrientationKeys.brotherLandscapeEnter,
    OrientationKeys.brotherPortraitExit,
    OrientationKeys.brotherEnterSignalMask,
    OrientationKeys.brotherEnterSignalRequired,
    OrientationKeys.brotherEnterTargetMask,
    OrientationKeys.brotherExitSignalMask,
    OrientationKeys.brotherExitSignalRequired,
    OrientationKeys.brotherExitTargetMask,
    OrientationKeys.brotherAutoExitCauses,
    OrientationKeys.brotherManualExitConfirmations,
    OrientationKeys.brotherManualExitSignalMask,
    OrientationKeys.brotherManualExitSignalRequired,
  ];

  int _mode = 0;
  bool _observing = false;
  bool _startupEvaluated = false;
  bool _inBed = false;
  Timer? _timer;
  int scheduledSlot = 0;
  int? editingSlot;
  int? _cachedSlot;

  int get activeSlot => _cachedSlot ??= BrotherOrientationConfig.storage.get(
    OrientationKeys.bedPresetSlot,
    defaultValue: 0,
  ) as int;

  void _setObserving(bool active) {
    if (active == _observing) return;
    _observing = active;
    if (active) {
      WidgetsBinding.instance.addObserver(this);
    } else {
      WidgetsBinding.instance.removeObserver(this);
    }
  }

  // compile 开头调用：读设置、挂好监听，再定一次当前是否生效及预设槽位
  Future<void> configure() async {
    _mode = OrientationPref.bedMode;
    await _arm();
  }

  Future<bool> _swapToSlot(int targetSlot) async {
    final box = BrotherOrientationConfig.storage;
    final currentSlot = activeSlot;
    if (currentSlot == targetSlot) return false;
    final currentSnap = <String, dynamic>{};
    for (final k in _presetKeys) {
      if (box.containsKey(k)) currentSnap[k] = box.get(k);
    }
    final slots = Map<dynamic, dynamic>.from(
      box.get(OrientationKeys.bedPresetSlots) as Map? ?? const {},
    );
    slots[currentSlot] = currentSnap;
    final rawTarget = slots[targetSlot];
    if (rawTarget is Map) {
      final toPut = <String, dynamic>{};
      final toDel = <String>[];
      for (final k in _presetKeys) {
        if (rawTarget.containsKey(k)) {
          toPut[k] = rawTarget[k];
        } else if (box.containsKey(k)) {
          toDel.add(k);
        }
      }
      if (toDel.isNotEmpty) await box.deleteAll(toDel);
      if (toPut.isNotEmpty) await box.putAll(toPut);
    }
    await box.putAll({
      OrientationKeys.bedPresetSlots: slots,
      OrientationKeys.bedPresetSlot: targetSlot,
    });
    _cachedSlot = targetSlot;
    return true;
  }

  Future<void> copySlotToActive(int sourceSlot) async {
    if (sourceSlot == activeSlot) return;
    final box = BrotherOrientationConfig.storage;
    final rawSlots = box.get(OrientationKeys.bedPresetSlots);
    if (rawSlots is! Map) return;
    final rawSource = rawSlots[sourceSlot];
    if (rawSource is! Map) return;
    final toPut = <String, dynamic>{};
    final toDel = <String>[];
    for (final k in _presetKeys) {
      if (rawSource.containsKey(k)) {
        toPut[k] = rawSource[k];
      } else if (box.containsKey(k)) {
        toDel.add(k);
      }
    }
    if (toDel.isNotEmpty) await box.deleteAll(toDel);
    if (toPut.isNotEmpty) await box.putAll(toPut);
  }

  // 保存当前槽位后不复制当前配置，直接将目标槽位清空为纯缺省值并切换过去
  Future<void> prepareCleanSlot(int targetSlot) async {
    final box = BrotherOrientationConfig.storage;
    final currentSlot = activeSlot;
    final slots = Map<dynamic, dynamic>.from(
      box.get(OrientationKeys.bedPresetSlots) as Map? ?? const {},
    );
    if (currentSlot != targetSlot) {
      final currentSnap = <String, dynamic>{};
      for (final k in _presetKeys) {
        if (box.containsKey(k)) currentSnap[k] = box.get(k);
      }
      slots[currentSlot] = currentSnap;
    }
    slots[targetSlot] = <String, dynamic>{};
    final toDel = <String>[
      for (final k in _presetKeys)
        if (box.containsKey(k)) k,
    ];
    if (toDel.isNotEmpty) await box.deleteAll(toDel);
    await box.putAll({
      OrientationKeys.bedPresetSlots: slots,
      OrientationKeys.bedPresetSlot: targetSlot,
    });
    _cachedSlot = targetSlot;
  }

  // 定下当前是否生效、挂好下一次判断；状态或槽位变化了返回 true
  Future<bool> _arm() async {
    _timer?.cancel();
    if (_mode == 0) {
      _startupEvaluated = true;
      _inBed = false;
      _setObserving(false);
      scheduledSlot = activeSlot;
      final nextLock = OrientationPref.manualVirtualLock;
      if (nextLock == OrientationPlatform.virtualLock) return false;
      OrientationPlatform.virtualLock = nextLock;
      return true;
    }
    DateTime? now;
    var t = 0;
    var start = 0;
    var end = 0;
    final bool nowInBed;
    if (_mode == 1 || _mode == 3) {
      now = DateTime.now();
      t = now.hour * 60 + now.minute;
      start = OrientationPref.bedStart;
      end = OrientationPref.bedEnd;
      nowInBed = start <= end ? t >= start && t < end : t >= start || t < end;
    } else {
      nowInBed =
          (_mode == 2 || _mode == 4) &&
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark;
    }
    final startupOnly =
        (_mode == 3 || _mode == 4) && OrientationPref.bedEnterOnStartupOnly;
    final inBed = !_startupEvaluated
        ? nowInBed
        : (startupOnly && !_inBed && nowInBed ? false : nowInBed);
    _startupEvaluated = true;
    _inBed = inBed;

    final needWatch = !startupOnly || inBed;
    _setObserving(needWatch);
    if (now != null && needWatch) {
      var minutes = (inBed ? end : start) - t;
      if (minutes < 1) minutes += 1440;
      _timer = Timer(
        Duration(seconds: minutes * 60 - now.second + 1),
        _refresh,
      );
    }
    final nextLock =
        OrientationPref.manualVirtualLock ||
        ((_mode == 1 || _mode == 2) && inBed);
    scheduledSlot = (_mode == 3 || _mode == 4)
        ? (inBed ? OrientationPref.bedNightSlot : OrientationPref.bedDaySlot)
        : activeSlot;
    if (!await _swapToSlot(
          (_mode == 3 || _mode == 4)
              ? (editingSlot ?? scheduledSlot)
              : activeSlot,
        ) &&
        nextLock == OrientationPlatform.virtualLock) {
      return false;
    }
    OrientationPlatform.virtualLock = nextLock;
    return true;
  }

  Future<bool> tryEnterOnLatch() async {
    if ((_mode != 3 && _mode != 4) ||
        _inBed ||
        !OrientationPref.bedEnterOnAppLatch) {
      return false;
    }
    if (_mode == 3) {
      final t = DateTime.now().hour * 60 + DateTime.now().minute;
      final start = OrientationPref.bedStart;
      final end = OrientationPref.bedEnd;
      if (!(start <= end ? t >= start && t < end : t >= start || t < end)) {
        return false;
      }
    } else if (WidgetsBinding.instance.platformDispatcher.platformBrightness !=
        Brightness.dark) {
      return false;
    }
    _inBed = true;
    await _refresh();
    return true;
  }

  // 生效状态或预设槽位翻转了才重新编译
  Future<void> _refresh() async {
    if (await _arm()) {
      await OrientationPolicy._compileBody();
      if (OrientationPolicy._brotherAppPhaseActive) {
        await OrientationPolicy.restoreApp();
      }
    }
  }

  @override
  void didChangePlatformBrightness() {
    if (_mode == 2 || _mode == 4) _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_mode != 1 && _mode != 3) return;
    if (state == AppLifecycleState.resumed) {
      _refresh();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }
}

final class _BrotherAppProposedRuntime with WidgetsBindingObserver {
  StreamSubscription<int>? _sub;
  int _allowedMask = 0;

  void arm(int allowedMask) {
    clear();
    final mask = allowedMask & OrientationPolicy.effectiveFinalMask;
    if (!OrientationPolicy.supportsProposedRotation || mask == 0) return;
    _allowedMask = mask;
    WidgetsBinding.instance.addObserver(this);
    _sub = OrientationPlatform.proposedRotations.listen(_onRotation);
  }

  void clear() {
    if (_allowedMask != 0) {
      WidgetsBinding.instance.removeObserver(this);
      _allowedMask = 0;
    }
    _sub?.cancel();
    _sub = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _sub?.cancel();
      _sub = null;
    } else if (state == AppLifecycleState.resumed &&
        _allowedMask != 0 &&
        _sub == null) {
      _sub = OrientationPlatform.proposedRotations.listen(_onRotation);
    }
  }

  void _onRotation(int rotation) {
    if (rotation < 0 || rotation > 3) return;
    final bit = const [
      OrientationMask.portraitUp,
      OrientationMask.landscapeLeft,
      OrientationMask.portraitDown,
      OrientationMask.landscapeRight,
    ][rotation];
    if (_allowedMask & bit == 0) return;
    OrientationPolicy._applyDirectionBit(bit);
  }
}

const int _kNativeOrientationMaskBits =
    (1 << OrientationMask.portraitUp) |
    (1 << OrientationMask.portraitDown) |
    (1 << OrientationMask.landscapeLeft) |
    (1 << OrientationMask.landscapeRight) |
    (1 << OrientationMask.portrait) |
    (1 << OrientationMask.landscape) |
    (1 << 13);

const int _kFinalNativeOrientationMaskBits =
    _kNativeOrientationMaskBits | (1 << OrientationMask.all);

const List<int> _kFirstOrientationBit = <int>[
  0,
  1,
  2,
  1,
  4,
  1,
  4,
  1,
  8,
  1,
  8,
  1,
  4,
  1,
  4,
  1,
];

int _pickGuardTarget(int mask, int current) {
  final sameAxis =
      mask &
      (current & OrientationMask.portrait != 0
          ? OrientationMask.portrait
          : OrientationMask.landscape);
  return _kFirstOrientationBit[(sameAxis != 0 ? sameAxis : mask) & 15];
}

final class _MetricsInsetsFilter {
  double _w = -1;
  double _h = -1;
  double _il = 0;
  double _it = 0;
  double _ir = 0;
  double _ib = 0;
  double _pl = 0;
  double _pt = 0;
  double _pr = 0;
  double _pb = 0;

  void snapshot() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) {
      _w = -1;
      return;
    }
    final v = views.first;
    final s = v.physicalSize;
    final ins = v.viewInsets;
    final pad = v.viewPadding;
    _w = s.width;
    _h = s.height;
    _il = ins.left;
    _it = ins.top;
    _ir = ins.right;
    _ib = ins.bottom;
    _pl = pad.left;
    _pt = pad.top;
    _pr = pad.right;
    _pb = pad.bottom;
  }

  void reset() => _w = -1;

  bool isInsetsOnlyChange() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return false;
    final v = views.first;
    final s = v.physicalSize;
    final ins = v.viewInsets;
    final pad = v.viewPadding;
    final skip =
        _w == s.width &&
        _h == s.height &&
        _pl == pad.left &&
        _pt == pad.top &&
        _pr == pad.right &&
        _pb == pad.bottom &&
        (_il != ins.left ||
            _it != ins.top ||
            _ir != ins.right ||
            _ib != ins.bottom);
    _w = s.width;
    _h = s.height;
    _il = ins.left;
    _it = ins.top;
    _ir = ins.right;
    _ib = ins.bottom;
    _pl = pad.left;
    _pt = pad.top;
    _pr = pad.right;
    _pb = pad.bottom;
    return skip;
  }
}

final class _BrotherAppRuntimeLatch with WidgetsBindingObserver {
  BrotherPhaseConfig? _targetPhase;
  int _targetMask = 0;
  int _allowedMask = OrientationMask.all;
  bool _edgeTriggered = false;
  bool _targetMatched = false;
  bool _active = false;
  bool _checking = false;
  int _generation = 0;
  final _MetricsInsetsFilter _metrics = _MetricsInsetsFilter();

  void arm(
    BrotherPhaseConfig phase, {
    required int allowedMask,
    required int initialDirectionBit,
  }) {
    clear();
    final interpreted = OrientationPolicy.interpretBrotherAppRuntimeLatch(
      phase,
      allowedMask: allowedMask,
    );
    if (!interpreted.enabled) return;
    _targetPhase = interpreted.targetPhase;
    _targetMask = interpreted.targetMask;
    _allowedMask = allowedMask;
    _edgeTriggered = interpreted.edgeTriggered;
    _targetMatched = initialDirectionBit & _targetMask != 0;
    _active = true;
    _metrics.snapshot();
    WidgetsBinding.instance.addObserver(this);
  }

  void clear() {
    _generation++;
    _targetPhase = null;
    _targetMask = 0;
    _allowedMask = OrientationMask.all;
    _edgeTriggered = false;
    _targetMatched = false;
    if (!_active) return;
    _active = false;
    _metrics.reset();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeMetrics() {
    if (!_active || _checking || _metrics.isInsetsOnlyChange()) return;
    _check();
  }

  void checkNow() {
    if (_active && !_edgeTriggered && _targetMatched && !_checking) _check();
  }

  Future<void> _check() async {
    final generation = _generation;
    _checking = true;
    try {
      final phase = _targetPhase;
      if (phase == null) return;
      final current =
          await OrientationPlatform.currentOrientationBit() ??
          OrientationPolicy._currentWindowAxisBit();
      if (!_active || generation != _generation) return;
      final matched = current & _targetMask != 0;
      if (_edgeTriggered) {
        final trigger = !_targetMatched && matched;
        _targetMatched = matched;
        if (!trigger) return;
      } else if (!matched) {
        return;
      }
      final allowedMask = _allowedMask;
      clear();
      if (await OrientationPolicy._bedMode.tryEnterOnLatch()) return;
      OrientationPolicy.setBrotherActiveAllowedMask(
        allowedMask,
        phase,
        appPhase: true,
      );
      await OrientationPolicy.applyBrotherRuntime(
        phase,
        allowedMask: allowedMask,
        appPhase: true,
      );
    } finally {
      _checking = false;
    }
  }
}

final class _BrotherOrientationGuard with WidgetsBindingObserver {
  int _mask = OrientationMask.all;
  bool _active = false;
  bool _checking = false;
  final _MetricsInsetsFilter _metrics = _MetricsInsetsFilter();

  void update(int mask) {
    _mask = mask;
    final active =
        Platform.isAndroid && mask != 0 && mask != OrientationMask.all;
    if (active == _active) return;
    _active = active;
    if (active) {
      _metrics.snapshot();
      WidgetsBinding.instance.addObserver(this);
    } else {
      _metrics.reset();
      WidgetsBinding.instance.removeObserver(this);
    }
  }

  @override
  void didChangeMetrics() {
    if (!_active || _checking || _metrics.isInsetsOnlyChange()) return;
    _check();
  }

  Future<void> _check() async {
    _checking = true;
    try {
      final current = await OrientationPlatform.currentOrientationBit();
      if (current == null || _mask & current != 0) return;
      final target = _pickGuardTarget(_mask, current);
      if (target != 0) await OrientationPolicy._applyDirectionBit(target);
    } finally {
      _checking = false;
    }
  }
}

final class _FinalOrientationGuard with WidgetsBindingObserver {
  bool _active = false;
  bool _checking = false;
  final _MetricsInsetsFilter _metrics = _MetricsInsetsFilter();

  void update() {
    final mask = OrientationPolicy.finalDirectionMask;
    final active =
        !OrientationPolicy.isBrotherTech &&
        Platform.isAndroid &&
        mask != 0 &&
        !(mask > 0 &&
            mask < 16 &&
            (_kFinalNativeOrientationMaskBits & (1 << mask)) != 0);
    if (active == _active) return;
    _active = active;
    if (active) {
      _metrics.snapshot();
      WidgetsBinding.instance.addObserver(this);
    } else {
      _metrics.reset();
      WidgetsBinding.instance.removeObserver(this);
    }
  }

  @override
  void didChangeMetrics() {
    if (!_active || _checking || _metrics.isInsetsOnlyChange()) return;
    _check();
  }

  Future<void> _check() async {
    _checking = true;
    try {
      final current = await OrientationPlatform.currentOrientationBit();
      if (current == null) return;
      final mask = OrientationPolicy.finalDirectionMask;
      if (mask == 0 || mask == OrientationMask.all || mask & current != 0) {
        return;
      }
      final target = _pickGuardTarget(mask, current);
      if (target != 0) await OrientationPolicy._applyDirectionBit(target);
    } finally {
      _checking = false;
    }
  }
}
