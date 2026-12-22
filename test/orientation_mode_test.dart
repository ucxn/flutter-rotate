import 'package:brother_orientation/src/orientation_mode.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 配置按枚举序号存盘：新选项只能加在末尾，改顺序会让用户的设置串位。
  test('枚举顺序不许动', () {
    expect(BrotherRuntimeMode.values.map((e) => e.name), [
      'inheritRequest',
      'unspecified',
      'landscape',
      'portrait',
      'user',
      'behind',
      'sensor',
      'noSensor',
      'sensorLandscape',
      'sensorPortrait',
      'reverseLandscape',
      'reversePortrait',
      'fullSensor',
      'userLandscape',
      'userPortrait',
      'fullUser',
      'locked',
      'followSystemAllowed',
      'alwaysAutoAllowed',
      'systemGate',
      'appGravity',
      'proposedSystem',
    ]);
    expect(BrotherDirectionAction.values.map((e) => e.name), [
      'keepCurrent',
      'systemCurrent',
      'startupDirection',
      'video',
      'ratio',
      'portrait',
      'landscape',
      'portraitUp',
      'portraitDown',
      'landscapeLeft',
      'landscapeRight',
      'triggerDirection',
      'startupLogicalDirection',
    ]);
    expect(BrotherRuntimeActivation.values.map((e) => e.name), [
      'immediate',
      'afterSourceChange',
    ]);
    expect(BrotherAllowedBasis.values.map((e) => e.name), [
      'fixed',
      'entryAxis',
      'entryExact',
    ]);
    expect(BrotherRuntimeLatchAxis.values.map((e) => e.name), [
      'off',
      'portrait',
      'landscape',
      'portraitEdge',
      'landscapeEdge',
    ]);
    expect(OrientationPolicyMode.values.map((e) => e.name), [
      'simple',
      'advanced',
      'brotherTech',
    ]);
  });

  test('三个阶段的默认配置能原样存取', () {
    for (final config in [
      BrotherPhaseConfig.defaultApp,
      BrotherPhaseConfig.defaultWindowed,
      BrotherPhaseConfig.defaultFullscreen,
    ]) {
      final restored = BrotherPhaseConfig.fromStorage(config.toStorage());
      expect(restored.toStorage(), config.toStorage());
    }
  });

  test('返回时按横竖取各自的旋转方式，没设就沿用运行期间的', () {
    final config = BrotherPhaseConfig.defaultFullscreen.withResumeRuntime(
      landscape: true,
      mode: BrotherRuntimeMode.locked,
    );
    expect(
      config.runtimeForResume(OrientationMask.landscapeLeft),
      BrotherRuntimeMode.locked,
    );
    expect(
      config.runtimeForResume(OrientationMask.portraitUp),
      config.runtimeMode,
    );
    // copyWith 不能把返回时的设置弄丢
    expect(
      config.copyWith(angleDegrees: 45).resumeLandscapeRuntimeMode,
      BrotherRuntimeMode.locked,
    );
  });

  test('方向掩码组合正确', () {
    expect(OrientationMask.portrait, 3);
    expect(OrientationMask.landscape, 12);
    expect(OrientationMask.all, 15);
  });
}