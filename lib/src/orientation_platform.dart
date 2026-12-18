import 'dart:async' show Stream;
import 'dart:io' show Platform;

import 'package:brother_orientation/src/bed_overlay.dart';
import 'package:brother_orientation/src/gravity_sensor_config.dart';
import 'package:flutter/services.dart';

abstract final class OrientationPlatform {
  static const _channel = MethodChannel('brother_orientation/method');
  static const _proposedRotationChannel =
      EventChannel('brother_orientation/proposed');

  static const _gravityRotationChannel =
      EventChannel('brother_orientation/gravity');
  static int? _gravityAngle;
  static bool _gravityListening = false;

  static final Stream<int> proposedRotations = _proposedRotationChannel
      .receiveBroadcastStream()
      .where((value) => value is int)
      .map((value) => BedOverlay.shiftRotation(value as int));

  static Stream<int> gravityRotations(int angleDegrees) {
    _gravityAngle = angleDegrees;
    _gravityListening = true;
    return _gravityRotationChannel
        .receiveBroadcastStream(
          Platform.isAndroid
              ? GravitySensorConfig.payload(angleDegrees)
              : angleDegrees,
        )
        .map((value) => BedOverlay.shiftRotation(value as int));
  }

  static void setGravityAngle(int angleDegrees) {
    if (!Platform.isAndroid || !_gravityListening || _gravityAngle == angleDegrees) {
      return;
    }
    _gravityAngle = angleDegrees;
    _channel.invokeMethod<void>(
      'updateGravityConfig',
      GravitySensorConfig.payload(angleDegrees),
    );
  }

  static void clearGravityListening() {
    _gravityListening = false;
    _gravityAngle = null;
  }

  static void syncLiveGravityConfig() {
    final angle = _gravityAngle;
    if (!Platform.isAndroid || !_gravityListening || angle == null) return;
    _channel.invokeMethod<void>(
      'updateGravityConfig',
      GravitySensorConfig.payload(angle),
    );
  }

  // 被窝模式生效时为 true：系统旋转锁一律当作开着
  static bool virtualLock = false;

  static Future<bool> systemAutoRotate() async {
    if (virtualLock) return false;
    if (!Platform.isAndroid) return true;
    return await _channel.invokeMethod<bool>('systemAutoRotate') ?? true;
  }

  static Future<void> setAndroidRequestedOrientation(int value) async {
    if (!Platform.isAndroid) return;
    if (virtualLock) {
      value = switch (value) {
        AndroidRequestedOrientation.unspecified ||
        AndroidRequestedOrientation.user ||
        AndroidRequestedOrientation.sensor ||
        AndroidRequestedOrientation.sensorLandscape ||
        AndroidRequestedOrientation.sensorPortrait ||
        AndroidRequestedOrientation.fullSensor ||
        AndroidRequestedOrientation.userLandscape ||
        AndroidRequestedOrientation.userPortrait ||
        AndroidRequestedOrientation.fullUser =>
          AndroidRequestedOrientation.locked,
        _ => value,
      };
    }
    await _channel.invokeMethod<void>('setRequestedOrientation', value);
  }

  static Future<int?> currentOrientationBit() async {
    if (!Platform.isAndroid && !Platform.isIOS) return null;
    final value = await _channel.invokeMethod<int>('currentOrientation');
    return switch (value) {
      AndroidRequestedOrientation.portrait => 1,
      AndroidRequestedOrientation.reversePortrait => 2,
      AndroidRequestedOrientation.landscape => 4,
      AndroidRequestedOrientation.reverseLandscape => 8,
      _ => null,
    };
  }

  static Future<void> setIosOrientationMask(int mask) async {
    if (!Platform.isIOS) return;
    await _channel.invokeMethod<void>('setIosOrientation', mask);
  }

  static Future<void> setIosSystemBars(List<int> args) async {
    if (!Platform.isIOS) return;
    await _channel.invokeMethod<void>('setIosSystemBars', args);
  }

  static Future<void> setAndroidSystemBars(List<int> args) async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>('setAndroidSystemBars', args);
  }

  static Future<String> iosSensorLab(String action, [int arg = 0]) async {
    if (!Platform.isIOS) return '仅限苹果设备';
    return await _channel.invokeMethod<String>('iosSensorLab', {
          'action': action,
          'arg': arg,
        }) ??
        '';
  }
}

abstract final class AndroidRequestedOrientation {
  static const int unspecified = -1;
  static const int landscape = 0;
  static const int portrait = 1;
  static const int user = 2;
  static const int behind = 3;
  static const int sensor = 4;
  static const int noSensor = 5;
  static const int sensorLandscape = 6;
  static const int sensorPortrait = 7;
  static const int reverseLandscape = 8;
  static const int reversePortrait = 9;
  static const int fullSensor = 10;
  static const int userLandscape = 11;
  static const int userPortrait = 12;
  static const int fullUser = 13;
  static const int locked = 14;
}