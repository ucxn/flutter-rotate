// ignore_for_file: deprecated_member_use
import 'dart:io' show Platform;

import 'package:bro_rotate/src/bed_overlay.dart';
import 'package:bro_rotate/src/fullscreen_mode.dart';
import 'package:bro_rotate/src/orientation_diagnostics.dart';
import 'package:bro_rotate/src/orientation_mode.dart';
import 'package:bro_rotate/src/orientation_policy.dart';
import 'package:bro_rotate/src/orientation_storage.dart';
import 'package:bro_rotate/src/ui/gravity_sensor_settings.dart';
import 'package:bro_rotate/src/ui/license_page.dart';
import 'package:bro_rotate/src/ui/runtime_mode_picker.dart';
import 'package:bro_rotate/src/ui/setting_widgets.dart';
import 'package:bro_rotate/src/ui/system_bar_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

class OrientationSettingsPage extends StatefulWidget {
  const OrientationSettingsPage({
    super.key,
    this.slotPresets = const [],
    this.appBarActionBuilder,
    this.firstRunBuilder,
  });

  /// Storage key recording whether the first-run guide has been dismissed.
  static const guideDoneKey = 'orientationGuideDone';

  final List<(String, Future<void> Function(int slot))> slotPresets;
  final Widget Function(BuildContext context, VoidCallback refresh)?
  appBarActionBuilder;

  /// Optional widget replacing the policy detail section until [guideDoneKey] is set.
  final Widget Function(BuildContext context, VoidCallback done)?
  firstRunBuilder;

  @override
  State<OrientationSettingsPage> createState() =>
      _OrientationSettingsPageState();
}

class _OrientationSettingsPageState extends State<OrientationSettingsPage> {
  BrotherOrientationPhase _brotherPhase = BrotherOrientationPhase.app;
  int _presetRev = 0;
  final int _enterCompileSeq = OrientationPolicy.compileSeq;

  @override
  void dispose() {
    if (OrientationPolicy.editingPresetSlot != null) {
      OrientationPolicy.setEditingPresetSlot(null);
    } else if (OrientationPolicy.compileSeq != _enterCompileSeq) {
      OrientationPolicy.restoreApp();
    }
    super.dispose();
  }

  Future<void> _select<T extends Enum>({
    required String title,
    required T value,
    required List<T> values,
    required String key,
    required String Function(T value) label,
  }) async {
    final res = await showDialog<T>(
      context: context,
      builder: (context) => BrotherSelectDialog<T>(
        title: title,
        value: value,
        values: values.map((e) => (e, label(e))).toList(),
      ),
    );
    if (res == null) return;
    await BrotherOrientationConfig.storage.put(key, res.index);
    if (key == OrientationKeys.orientationPolicyMode) {
      await BrotherOrientationConfig.storage.put(
        OrientationSettingsPage.guideDoneKey,
        true,
      );
    }
    await OrientationPolicy.compile();
    if (mounted) setState(() {});
  }

  Future<void> _finishGuide() async {
    await BrotherOrientationConfig.storage.put(
      OrientationSettingsPage.guideDoneKey,
      true,
    );
    if (mounted) setState(() => _presetRev++);
  }

  String _hhmm(int minutes) {
    final h = minutes ~/ 60;
    return '$h:${(minutes - h * 60).toString().padLeft(2, '0')}';
  }

  String _slotName(int slot) => '槽位 ${slot + 1}';

  String _overlayLabel(int mode) => switch (mode) {
    1 => '画面旋转（阳奉阴违）顺时针 90°',
    2 => '画面旋转（阳奉阴违）180°',
    3 => '画面旋转（阳奉阴违）逆时针 90°',
    5 => '底层方向映射 +90°（右侧躺）',
    6 => '底层方向映射 +180°',
    7 => '底层方向映射 +270°（左侧躺）',
    _ => '关闭',
  };

  Future<void> _selectOrientationOverlay() async {
    final res = await showDialog<int>(
      context: context,
      builder: (context) => BrotherSelectDialog<int>(
        title: '方向叠加层（画面旋转 / 底层映射）',
        value: OrientationPref.orientationOverlay,
        values: const [
          (0, '关闭'),
          (1, '画面旋转（阳奉阴违）顺时针 90°'),
          (2, '画面旋转（阳奉阴违）180°'),
          (3, '画面旋转（阳奉阴违）逆时针 90°'),
          (5, '底层方向映射 +90°（右侧躺）'),
          (6, '底层方向映射 +180°'),
          (7, '底层方向映射 +270°（左侧躺）'),
        ],
      ),
    );
    if (res == null || res == OrientationPref.orientationOverlay) return;
    await BrotherOrientationConfig.storage.put(
      OrientationKeys.orientationOverlay,
      res,
    );
    if ((Platform.isAndroid || Platform.isIOS)) {
      await OrientationPolicy.compile();
      await OrientationPolicy.restoreApp();
    } else {
      BedOverlay.sync(res);
    }
    if (mounted) setState(() {});
  }

  Future<void> _selectAutoSlot({
    required String title,
    required String key,
    required int current,
  }) async {
    final res = await showDialog<int>(
      context: context,
      builder: (context) => BrotherSelectDialog<int>(
        title: title,
        value: current,
        values: [
          for (var i = 0; i < OrientationPolicy.presetSlotCount; i++)
            (i, _slotName(i)),
        ],
      ),
    );
    if (res == null || res == current) return;
    await BrotherOrientationConfig.storage.put(key, res);
    await OrientationPolicy.compile();
    await OrientationPolicy.restoreApp();
    if (mounted) setState(() => _presetRev++);
  }

  Future<void> _copyFromOtherSlot() async {
    final active = OrientationPolicy.activePresetSlot;
    final res = await showDialog<int>(
      context: context,
      builder: (context) => BrotherSelectDialog<int>(
        title: '复制到${_slotName(active)}',
        value: -1,
        values: [
          for (var i = 0; i < OrientationPolicy.presetSlotCount; i++)
            if (i != active) (i, '从${_slotName(i)}复制'),
          (-2, '从零开始'),
        ],
      ),
    );
    if (res == null) return;
    if (res >= 0) {
      await OrientationPolicy.copyPresetSlotToActive(res);
    } else if (res == -2) {
      if (!mounted) return;
      final presets = widget.slotPresets;
      final choice = await showDialog<int>(
        context: context,
        builder: (context) => BrotherSelectDialog<int>(
          title: '从零开始（${_slotName(active)}）',
          value: -2,
          values: [
            for (var i = 0; i < presets.length; i++) (i, presets[i].$1),
            (-1, '从零开始（清空该槽位）'),
          ],
        ),
      );
      if (choice == null) return;
      if (choice == -1) {
        await OrientationPolicy.resetPresetSlotToDefaults(active);
      } else {
        await presets[choice].$2(active);
      }
    }
    if (mounted) setState(() => _presetRev++);
  }

  Future<void> _selectBedMode() async {
    var startupOnly = OrientationPref.bedEnterOnStartupOnly;
    var enterOnLatch = OrientationPref.bedEnterOnAppLatch;
    final currentMode = OrientationPref.bedMode;
    const items = <(int, String)>[
      (0, '关'),
      (1, '按时段'),
      (2, '跟随系统深色'),
      (3, '按时段切换预设'),
      (4, '按深浅切换预设'),
    ];
    final mode = await showDialog<int>(
      context: context,
      builder: (context) {
        final titleMedium = Theme.of(context).textTheme.titleMedium;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            clipBehavior: Clip.hardEdge,
            title: const Text('被窝模式'),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioGroup<int>(
                    groupValue: currentMode,
                    onChanged: (v) =>
                        Navigator.of(context).pop(v ?? currentMode),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final item in items)
                          RadioListTile<int>(
                            dense: true,
                            toggleable: true,
                            value: item.$1,
                            title: Text(item.$2, style: titleMedium),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 8),
                  CheckboxListTile(
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: startupOnly,
                    title: const Text('只在启动 APP 时换夜间预设'),
                    subtitle: const Text(
                      '只对两种“切换预设”有效：使用中到点或变深色也不中途切过去，回到白天照常切回',
                    ),
                    onChanged: (v) async {
                      final next = v ?? false;
                      setDialogState(() => startupOnly = next);
                      await BrotherOrientationConfig.storage.put(
                        OrientationKeys.bedEnterOnStartupOnly,
                        next,
                      );
                      await OrientationPolicy.compile();
                      if (mounted) setState(() => _presetRev++);
                    },
                  ),
                  CheckboxListTile(
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: enterOnLatch,
                    title: const Text('一次性切换时顺便换夜间预设'),
                    subtitle: const Text(
                      '只对两种“切换预设”有效：普通页面触发一次性切换且已是夜间时换过去，和上一项互不影响',
                    ),
                    onChanged: (v) async {
                      setDialogState(() => enterOnLatch = v ?? false);
                      await BrotherOrientationConfig.storage.put(
                        OrientationKeys.bedEnterOnAppLatch,
                        enterOnLatch,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (mode == null || !mounted) return;
    if (mode == 1 || mode == 3) {
      final bedStart = OrientationPref.bedStart;
      final bedStartH = bedStart ~/ 60;
      final start = await showTimePicker(
        context: context,
        helpText: '开始',
        initialTime: TimeOfDay(
          hour: bedStartH,
          minute: bedStart - bedStartH * 60,
        ),
      );
      if (start == null || !mounted) return;
      final bedEnd = OrientationPref.bedEnd;
      final bedEndH = bedEnd ~/ 60;
      final end = await showTimePicker(
        context: context,
        helpText: '结束',
        initialTime: TimeOfDay(hour: bedEndH, minute: bedEnd - bedEndH * 60),
      );
      if (end == null) return;
      await BrotherOrientationConfig.storage.putAll({
        OrientationKeys.bedStart: start.hour * 60 + start.minute,
        OrientationKeys.bedEnd: end.hour * 60 + end.minute,
      });
    }
    await BrotherOrientationConfig.storage.put(OrientationKeys.bedMode, mode);
    if (mode != 3 && mode != 4 && OrientationPolicy.editingPresetSlot != null) {
      await OrientationPolicy.setEditingPresetSlot(null);
    } else {
      await OrientationPolicy.compile();
    }
    if (mounted) setState(() => _presetRev++);
  }

  Future<void> _showAngleDegreesDialog({
    required String key,
    required int value,
  }) async {
    final res = await showGravityNumberDialog(
      context,
      title: 'APP 重力判定横竖的倾斜角度',
      value: value.toDouble(),
      sliderMin: 0,
      sliderMax: 90,
      divisions: 90,
      integer: true,
      suffix: '°',
      hint: '建议 10°–90°（离水平面的抬起角）。≤ 0° 等价于永不判平放，> 90° 等价于始终视为平放。',
    );
    if (res == null) return;
    await BrotherOrientationConfig.storage.put(key, res.toInt());
    await OrientationPolicy.compile();
    if (mounted) setState(() {});
  }

  Future<void> _showFinalDirectionMaskDialog() async {
    var mask = OrientationPref.finalDirectionMask;
    final res = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Widget item(String title, int bit) => CheckboxListTile(
            title: Text(title),
            value: mask & bit != 0,
            onChanged: (value) {
              setDialogState(() {
                if (value == true) {
                  mask |= bit;
                } else {
                  mask &= ~bit;
                }
              });
            },
          );
          return AlertDialog(
            title: const Text('最多能转到哪些方向'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  item('正竖屏', OrientationMask.portraitUp),
                  item('倒竖屏', OrientationMask.portraitDown),
                  item('左横屏', OrientationMask.landscapeLeft),
                  item('右横屏', OrientationMask.landscapeRight),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(mask),
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
    if (res == null) return;
    await BrotherOrientationConfig.storage.put(
      OrientationKeys.finalDirectionMask,
      res,
    );
    await OrientationPolicy.compile();
    if (mounted) setState(() {});
  }

  String _manualExitVetoUnlockLabel(int mask) {
    final labels = <String>[
      if (mask & ManualExitVetoUnlockMask.leaveLandscape != 0) '手机竖回来后',
      if (mask & ManualExitVetoUnlockMask.videoChange != 0) '切换视频',
      if (mask & ManualExitVetoUnlockMask.manualFullscreen != 0) '手动重进全屏',
    ];
    final base = labels.isEmpty ? '都不恢复（退出播放页才恢复）' : labels.join('、');
    return mask & ManualExitVetoUnlockMask.lockOnAnyExit != 0
        ? '$base（竖屏退出也暂停）'
        : base;
  }

  Widget _manualExitVetoTile() => _selectTile(
    title: '手动退出全屏后何时恢复自动横屏',
    subtitle: _manualExitVetoUnlockLabel(
      OrientationPref.manualExitVetoUnlockMask,
    ),
    onTap: _showManualExitVetoUnlockDialog,
  );

  Future<void> _showManualExitVetoUnlockDialog() async {
    var mask = OrientationPref.manualExitVetoUnlockMask;
    final res = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Widget item(String title, int bit) => CheckboxListTile(
            title: Text(title),
            value: mask & bit != 0,
            onChanged: (value) {
              setDialogState(() {
                if (value == true) {
                  mask |= bit;
                } else {
                  mask &= ~bit;
                }
              });
            },
          );
          return AlertDialog(
            title: const Text('手动退出全屏后何时恢复自动横屏'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  item('手机竖回来后', ManualExitVetoUnlockMask.leaveLandscape),
                  item('切换视频', ManualExitVetoUnlockMask.videoChange),
                  item('手动重进全屏', ManualExitVetoUnlockMask.manualFullscreen),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('竖着手动退出也暂停自动横屏'),
                    subtitle: const Text('默认只有横着手动退出才暂停；开启后横着竖着都暂停'),
                    value: mask & ManualExitVetoUnlockMask.lockOnAnyExit != 0,
                    onChanged: (value) {
                      setDialogState(() {
                        if (value) {
                          mask |= ManualExitVetoUnlockMask.lockOnAnyExit;
                        } else {
                          mask &= ~ManualExitVetoUnlockMask.lockOnAnyExit;
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(mask),
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
    if (res == null) return;
    await BrotherOrientationConfig.storage.put(
      OrientationKeys.manualExitVetoUnlockMask,
      res,
    );
    await OrientationPolicy.compile();
    if (mounted) setState(() {});
  }

  Future<void> _showAutoExitCausesDialog() async {
    var mask = OrientationPref.advancedAutoExitCauses;
    final res = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Widget item(String title, int bit) => CheckboxListTile(
            title: Text(title),
            value: mask & bit != 0,
            onChanged: (value) {
              setDialogState(() {
                if (value == true) {
                  mask |= bit;
                } else {
                  mask &= ~bit;
                }
              });
            },
          );
          return AlertDialog(
            title: const Text('转竖着自动退出适用于哪些全屏'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                item('手动进入全屏', FullscreenEntryCauseMask.manual),
                item('播放自动进入全屏', FullscreenEntryCauseMask.playbackAuto),
                item('方向触发进入全屏', FullscreenEntryCauseMask.orientation),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(mask),
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
    if (res == null) return;
    await BrotherOrientationConfig.storage.put(
      OrientationKeys.advancedAutoExitCauses,
      res,
    );
    await OrientationPolicy.compile();
    if (mounted) setState(() {});
  }

  Future<void> _showManualExitConfirmationsDialog() async {
    var text = OrientationPref.advancedManualExitConfirmations.toString();
    final res = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('手动进入的全屏：竖置几次才自动退出'),
        content: TextFormField(
          initialValue: text,
          onChanged: (v) => text = v,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            helperText: '0 表示和其他全屏一样，竖过来就退出；填 N 表示要「横回去再竖过来」N 次才退出，防止躺着看时误退',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(int.tryParse(text)),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (res == null) return;
    await BrotherOrientationConfig.storage.put(
      OrientationKeys.advancedManualExitConfirmations,
      res,
    );
    await OrientationPolicy.compile();
    if (mounted) setState(() {});
  }

  String _autoExitCausesLabel(int mask) {
    final values = [
      if (mask & FullscreenEntryCauseMask.manual != 0) '手动',
      if (mask & FullscreenEntryCauseMask.playbackAuto != 0) '播放自动',
      if (mask & FullscreenEntryCauseMask.orientation != 0) '方向触发',
    ];
    return values.isEmpty ? '无' : values.join('、');
  }

  Widget _selectTile({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? subtitleColor,
  }) => ListTile(
    title: Text(title),
    subtitle: Text(
      subtitle,
      style: subtitleColor == null ? null : TextStyle(color: subtitleColor),
    ),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
    child: Text(
      text,
      style: TextStyle(color: Theme.of(context).colorScheme.primary),
    ),
  );

  Future<T?> _pickEnum<T extends Enum>({
    required String title,
    required T value,
    required List<T> values,
    required String Function(T value) label,
  }) => showDialog<T>(
    context: context,
    builder: (context) => BrotherSelectDialog<T>(
      title: title,
      value: value,
      values: values.map((e) => (e, label(e))).toList(),
    ),
  );

  BrotherPhaseConfig get _brotherPhaseConfig => switch (_brotherPhase) {
    BrotherOrientationPhase.app => OrientationPref.brotherAppPhase,
    BrotherOrientationPhase.windowed => OrientationPref.brotherWindowedPhase,
    BrotherOrientationPhase.fullscreen =>
      OrientationPref.brotherFullscreenPhase,
  };

  String get _brotherPhaseKey => switch (_brotherPhase) {
    BrotherOrientationPhase.app => OrientationKeys.brotherAppPhase,
    BrotherOrientationPhase.windowed => OrientationKeys.brotherWindowedPhase,
    BrotherOrientationPhase.fullscreen =>
      OrientationKeys.brotherFullscreenPhase,
  };

  Future<void> _writeBrotherPhase(BrotherPhaseConfig config) async {
    await BrotherOrientationConfig.storage.put(
      _brotherPhaseKey,
      config.toStorage(),
    );
    await OrientationPolicy.compile();
    if (mounted) setState(() {});
  }

  List<BrotherDirectionAction> _brotherActionValues({required bool resume}) {
    if (_brotherPhase == BrotherOrientationPhase.app) {
      return BrotherDirectionAction.values
          .where(
            (e) =>
                e != BrotherDirectionAction.video &&
                e != BrotherDirectionAction.ratio &&
                e != BrotherDirectionAction.triggerDirection,
          )
          .toList(growable: false);
    }
    if (_brotherPhase == BrotherOrientationPhase.windowed && !resume) {
      return BrotherDirectionAction.values
          .where((e) => e != BrotherDirectionAction.triggerDirection)
          .toList(growable: false);
    }
    return BrotherDirectionAction.values;
  }

  String _brotherRuntimeLabel(BrotherRuntimeMode mode) =>
      _brotherPhase == BrotherOrientationPhase.app &&
          mode == BrotherRuntimeMode.appGravity
      ? '${mode.desc}（APP 普通页面不可用）'
      : mode.desc;

  Future<void> _editBrotherEnterAction() async {
    final phase = _brotherPhaseConfig;
    final res = await _pickEnum(
      title: '进入这个阶段时的方向',
      value: phase.enterAction,
      values: _brotherActionValues(resume: false),
      label: (e) => e.desc,
    );
    if (res != null) await _writeBrotherPhase(phase.copyWith(enterAction: res));
  }

  Future<void> _editBrotherResumeAction() async {
    final phase = _brotherPhaseConfig;
    final res = await _pickEnum(
      title: '从下级页面返回时的方向',
      value: phase.resumeAction,
      values: _brotherActionValues(resume: true),
      label: (e) => e.desc,
    );
    if (res != null) {
      await _writeBrotherPhase(phase.copyWith(resumeAction: res));
    }
  }

  Future<void> _editBrotherRuntimeMode() async {
    final phase = _brotherPhaseConfig;
    final res = await showRuntimeModePicker(
      context,
      title: '运行期间的旋转方式',
      value: phase.runtimeMode.index,
      label: _brotherRuntimeLabel,
    );
    if (res == null) return;
    await _writeBrotherPhase(
      phase.copyWith(runtimeMode: BrotherRuntimeMode.values[res]),
    );
  }

  Future<void> _editBrotherResumeRuntime(bool landscape) async {
    final phase = _brotherPhaseConfig;
    final current = landscape
        ? phase.resumeLandscapeRuntimeMode
        : phase.resumePortraitRuntimeMode;
    final res = await showRuntimeModePicker(
      context,
      title: landscape ? '从下级以横屏返回后的旋转方式' : '从下级以竖屏返回后的旋转方式',
      value: current?.index ?? -1,
      label: _brotherRuntimeLabel,
      allowInherit: true,
    );
    if (res == null) return;
    await _writeBrotherPhase(
      phase.withResumeRuntime(
        landscape: landscape,
        mode: res < 0 ? null : BrotherRuntimeMode.values[res],
      ),
    );
  }

  Future<void> _editBrotherRuntimeLatchAxis() async {
    final phase = _brotherPhaseConfig;
    final res = await _pickEnum(
      title: '一次性切换旋转方式的条件',
      value: phase.runtimeLatchAxis,
      values: BrotherRuntimeLatchAxis.values,
      label: (e) => e.desc,
    );
    if (res != null) {
      await _writeBrotherPhase(phase.copyWith(runtimeLatchAxis: res));
    }
  }

  Future<void> _editBrotherRuntimeLatchMode() async {
    final phase = _brotherPhaseConfig;
    final res = await showRuntimeModePicker(
      context,
      title: '切换后的旋转方式',
      value: phase.runtimeLatchMode.index,
      label: _brotherRuntimeLabel,
    );
    if (res == null) return;
    await _writeBrotherPhase(
      phase.copyWith(runtimeLatchMode: BrotherRuntimeMode.values[res]),
    );
  }

  Future<void> _editBrotherRuntimeActivation() async {
    final phase = _brotherPhaseConfig;
    final res = await _pickEnum(
      title: '运行接管时机(GPT)|旋转方式何时生效（Claude书）',
      value: phase.runtimeActivation,
      values: BrotherRuntimeActivation.values,
      label: (e) => e.desc,
    );
    if (res != null) {
      await _writeBrotherPhase(phase.copyWith(runtimeActivation: res));
    }
  }

  Future<void> _editBrotherAllowedBasis() async {
    final phase = _brotherPhaseConfig;
    final res = await _pickEnum(
      title: '允许的方向怎么定',
      value: phase.allowedBasis,
      values: BrotherAllowedBasis.values,
      label: (e) => e.desc,
    );
    if (res != null) {
      await _writeBrotherPhase(phase.copyWith(allowedBasis: res));
    }
  }

  String _directionMaskLabel(int mask) {
    if (mask == 0) return '无';
    if (mask == OrientationMask.all) return '全部';
    return [
      if (mask & OrientationMask.portraitUp != 0) '正竖',
      if (mask & OrientationMask.portraitDown != 0) '倒竖',
      if (mask & OrientationMask.landscapeLeft != 0) '左横',
      if (mask & OrientationMask.landscapeRight != 0) '右横',
    ].join('、');
  }

  Future<int?> _directionMaskDialog({
    required String title,
    required int initial,
  }) {
    var mask = initial;
    return showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Widget item(String title, int bit) => CheckboxListTile(
            title: Text(title),
            value: mask & bit != 0,
            onChanged: (value) => setDialogState(() {
              mask = value == true ? mask | bit : mask & ~bit;
            }),
          );
          return AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  item('正竖屏', OrientationMask.portraitUp),
                  item('倒竖屏', OrientationMask.portraitDown),
                  item('左横屏', OrientationMask.landscapeLeft),
                  item('右横屏', OrientationMask.landscapeRight),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(mask),
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editBrotherAllowedMask() async {
    final phase = _brotherPhaseConfig;
    final res = await _directionMaskDialog(
      title: '固定允许的旋转方向',
      initial: phase.allowedMask,
    );
    if (res != null) await _writeBrotherPhase(phase.copyWith(allowedMask: res));
  }

  Future<void> _editBrotherAngle() async {
    final phase = _brotherPhaseConfig;
    final res = await showGravityNumberDialog(
      context,
      title: 'APP 重力判定横竖的倾斜角度',
      value: phase.angleDegrees.toDouble(),
      sliderMin: 0,
      sliderMax: 90,
      divisions: 90,
      integer: true,
      suffix: '°',
      hint: '建议 10°–90°（离水平面的抬起角）。≤ 0° 等价于永不判平放，> 90° 等价于始终视为平放。',
    );
    if (res != null) {
      await _writeBrotherPhase(phase.copyWith(angleDegrees: res.toInt()));
    }
  }

  String _signalMaskLabel(int mask) {
    final values = [
      if (mask & BrotherOrientationSignalMask.window != 0) '界面方向变化',
      if (mask & BrotherOrientationSignalMask.proposedSystem != 0) '系统建议方向变化',
      if (mask & BrotherOrientationSignalMask.appGravity != 0) 'APP 重力传感器方向变化',
    ];
    return values.isEmpty ? '无' : values.join(' + ');
  }

  String _triggerTargetMaskLabel(int rawMask) {
    final mask = rawMask & BrotherTriggerTargetMask.all;
    switch (mask) {
      case 0:
        return '无（未勾选任何触发组合）';
      case BrotherTriggerTargetMask.allLandscape:
        return '所有视频：设备横转';
      case BrotherTriggerTargetMask.allPortrait:
        return '所有视频：设备竖转';
      case BrotherTriggerTargetMask.matchVideo:
        return '与视频同向（横屏→横置，竖屏→竖置）';
      case BrotherTriggerTargetMask.oppositeVideo:
        return '与视频反向（横屏→竖置，竖屏→横置）';
      case BrotherTriggerTargetMask.all:
        return '所有视频：横竖任意切换';
    }
    String axisLabel(int bits) => switch (bits) {
      1 => '设备横置',
      2 => '设备竖置',
      3 => '横竖任意切换',
      _ => '',
    };
    final landBits = mask & 3;
    final portBits = (mask >> 2) & 3;
    return [
      if (landBits != 0) '横屏视频：${axisLabel(landBits)}',
      if (portBits != 0) '竖屏视频：${axisLabel(portBits)}',
    ].join('；');
  }

  Future<int?> _triggerTargetMaskDialog({
    required String title,
    required int initial,
  }) {
    var mask = initial & BrotherTriggerTargetMask.all;
    return showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Widget item(String label, int bit) => CheckboxListTile(
            title: Text(label),
            value: mask & bit != 0,
            onChanged: (value) {
              setDialogState(() {
                if (value == true) {
                  mask |= bit;
                } else {
                  mask &= ~bit;
                }
              });
            },
          );
          return AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  item(
                    '横屏视频 × 设备横置',
                    BrotherTriggerTargetMask.landscapeVideoLandscape,
                  ),
                  item(
                    '横屏视频 × 设备竖置',
                    BrotherTriggerTargetMask.landscapeVideoPortrait,
                  ),
                  item(
                    '竖屏视频 × 设备横置',
                    BrotherTriggerTargetMask.portraitVideoLandscape,
                  ),
                  item(
                    '竖屏视频 × 设备竖置',
                    BrotherTriggerTargetMask.portraitVideoPortrait,
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      '同一类视频同时勾选横置与竖置时，表示横竖任意切换均触发。',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(mask),
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editTriggerTargetMask(
    String key,
    int current,
    String title,
  ) async {
    final res = await _triggerTargetMaskDialog(title: title, initial: current);
    if (res != null) await _writeBrotherValue(key, res);
  }

  Future<int?> _signalMaskDialog({
    required String title,
    required int initial,
  }) {
    var mask = initial;
    return showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Widget item(String title, int bit) => CheckboxListTile(
            title: Text(title),
            value: mask & bit != 0,
            onChanged: (value) => setDialogState(() {
              mask = value == true ? mask | bit : mask & ~bit;
            }),
          );
          return AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  item('界面方向变化（窗口尺寸）', BrotherOrientationSignalMask.window),
                  item(
                    Platform.isAndroid
                        ? '系统建议方向（Android 14 起，旋转锁定时也可用）'
                        : '系统建议方向（苹果底层事件通道，旋转锁定时也可用）',
                    BrotherOrientationSignalMask.proposedSystem,
                  ),
                  item(
                    'APP 重力传感器方向变化',
                    BrotherOrientationSignalMask.appGravity,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(mask),
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<int?> _nonNegativeIntDialog({
    required String title,
    required int initial,
    String helper = '填 0 或更大的整数',
  }) {
    var text = initial.toString();
    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: text,
          onChanged: (v) => text = v,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(helperText: helper),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(int.tryParse(text)),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  Future<void> _writeBrotherValue(String key, Object value) async {
    await BrotherOrientationConfig.storage.put(key, value);
    await OrientationPolicy.compile();
    if (mounted) setState(() {});
  }

  Future<void> _toggleBrotherMaskBit(
    String key,
    int current,
    int bit,
    bool enabled,
  ) => _writeBrotherValue(key, enabled ? current | bit : current & ~bit);

  Future<void> _editSignalMask(String key, int current, String title) async {
    final res = await _signalMaskDialog(title: title, initial: current);
    if (res != null) await _writeBrotherValue(key, res);
  }

  Future<void> _editRequiredCount(String key, int current, String title) async {
    final res = await _nonNegativeIntDialog(
      title: title,
      initial: current,
      helper: '填 0 表示不需要任何信号；比勾选的信号还多就永远不会触发',
    );
    if (res != null) await _writeBrotherValue(key, res);
  }

  Widget _brotherBitSwitch({
    required String title,
    required String key,
    required int current,
    required int bit,
    String? subtitle,
  }) {
    final on = current & bit != 0;
    return ListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: brotherSmallSwitch(
        value: on,
        onChanged: (value) => _toggleBrotherMaskBit(key, current, bit, value),
      ),
      onTap: () => _toggleBrotherMaskBit(key, current, bit, !on),
    );
  }

  Widget _broGroup(ColorScheme cs, List<Widget> children) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(
          color: cs.primary.withValues(alpha: 0.45),
          width: 1.1,
        ),
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(11)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: cs.primary.withValues(alpha: 0.85),
                width: 3,
              ),
            ),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    ),
  );

  Widget _indent(List<Widget> children) => ListTileTheme.merge(
    contentPadding: const EdgeInsetsDirectional.only(start: 32, end: 16),
    child: Column(mainAxisSize: MainAxisSize.min, children: children),
  );

  List<Widget> _brotherPhaseTemplate(ColorScheme cs) {
    final phase = _brotherPhaseConfig;
    return [
      _broGroup(cs, [
        _selectTile(
          title: '进入这个阶段时的方向',
          subtitle: phase.enterAction.desc,
          onTap: _editBrotherEnterAction,
        ),
        if (_brotherPhase != BrotherOrientationPhase.fullscreen)
          _selectTile(
            title: '从下级页面返回时的方向',
            subtitle: phase.resumeAction.desc,
            onTap: _editBrotherResumeAction,
          ),
        _subDivider(cs),
        _selectTile(
          title: '运行期间的旋转方式',
          subtitle: _brotherRuntimeLabel(phase.runtimeMode),
          subtitleColor: runtimeModeColor(phase.runtimeMode, cs.brightness),
          onTap: _editBrotherRuntimeMode,
        ),
        if (_brotherPhase != BrotherOrientationPhase.fullscreen) ...[
          _selectTile(
            title: '从下级以横屏返回后的旋转方式',
            subtitle: phase.resumeLandscapeRuntimeMode == null
                ? '沿用「运行期间的旋转方式」'
                : _brotherRuntimeLabel(phase.resumeLandscapeRuntimeMode!),
            subtitleColor: phase.resumeLandscapeRuntimeMode == null
                ? null
                : runtimeModeColor(
                    phase.resumeLandscapeRuntimeMode!,
                    cs.brightness,
                  ),
            onTap: () => _editBrotherResumeRuntime(true),
          ),
          _selectTile(
            title: '从下级以竖屏返回后的旋转方式',
            subtitle: phase.resumePortraitRuntimeMode == null
                ? '沿用「运行期间的旋转方式」'
                : _brotherRuntimeLabel(phase.resumePortraitRuntimeMode!),
            subtitleColor: phase.resumePortraitRuntimeMode == null
                ? null
                : runtimeModeColor(
                    phase.resumePortraitRuntimeMode!,
                    cs.brightness,
                  ),
            onTap: () => _editBrotherResumeRuntime(false),
          ),
        ],
        _subDivider(cs),
        if (_brotherPhase == BrotherOrientationPhase.app) ...[
          _selectTile(
            title: '一次性切换旋转方式的条件',
            subtitle: phase.runtimeLatchAxis.desc,
            onTap: _editBrotherRuntimeLatchAxis,
          ),
          if (phase.runtimeLatchAxis != BrotherRuntimeLatchAxis.off)
            _indent([
              _selectTile(
                title: '切换后的旋转方式',
                subtitle: _brotherRuntimeLabel(phase.runtimeLatchMode),
                subtitleColor: runtimeModeColor(
                  phase.runtimeLatchMode,
                  cs.brightness,
                ),
                onTap: _editBrotherRuntimeLatchMode,
              ),
            ]),
        ],
        if (_brotherPhase != BrotherOrientationPhase.app)
          _selectTile(
            title: '旋转方式何时生效',
            subtitle: phase.runtimeActivation.desc,
            onTap: _editBrotherRuntimeActivation,
          ),
      ]),
      _broGroup(cs, [
        _selectTile(
          title: '允许方向以什么为准',
          subtitle: phase.allowedBasis.desc,
          onTap: _editBrotherAllowedBasis,
        ),
        _selectTile(
          title: '固定允许的方向',
          subtitle:
              '${_directionMaskLabel(phase.allowedMask)}${phase.allowedBasis == BrotherAllowedBasis.fixed ? '' : '（未选「固定方向」，此项不生效）'}',
          onTap: _editBrotherAllowedMask,
        ),
        _nestedBox(cs, [
          ListTile(
            title: const Text('重力 / 系统建议方向遵守旋转锁定'),
            subtitle: const Text('仅在使用重力传感器或系统建议方向时生效：系统旋转锁定开启时不自动跟转'),
            trailing: brotherSmallSwitch(
              value: phase.gravityFollowSystemLock,
              onChanged: (value) => _writeBrotherPhase(
                phase.copyWith(gravityFollowSystemLock: value),
              ),
            ),
            onTap: () => _writeBrotherPhase(
              phase.copyWith(
                gravityFollowSystemLock: !phase.gravityFollowSystemLock,
              ),
            ),
          ),
          if (_brotherPhase != BrotherOrientationPhase.app)
            _selectTile(
              title: 'APP 重力判定横竖的倾斜角度',
              subtitle: '${phase.angleDegrees}°',
              onTap: _editBrotherAngle,
            ),
          if (Platform.isAndroid) _gravityAdvancedTile('三个页面类型共用（全局生效）'),
        ]),
      ]),
    ];
  }

  Future<void> _editBrotherEntryOverride(
    FullscreenEntryCause cause,
    BrotherDirectionAction current,
    String title,
  ) async {
    final res = await _pickEnum(
      title: title,
      value: current,
      values: BrotherDirectionAction.values,
      label: (e) => e.desc,
    );
    if (res == null) return;
    await _writeBrotherValue(switch (cause) {
      FullscreenEntryCause.manual =>
        OrientationKeys.brotherFullscreenManualEnter,
      FullscreenEntryCause.playbackAuto =>
        OrientationKeys.brotherFullscreenPlaybackEnter,
      FullscreenEntryCause.orientation =>
        OrientationKeys.brotherFullscreenOrientationEnter,
    }, res.index);
  }

  Future<void> _editBrotherResumeOverride(
    FullscreenExitCause cause,
    BrotherDirectionAction current,
    String title,
  ) async {
    final res = await _pickEnum(
      title: title,
      value: current,
      values: BrotherDirectionAction.values,
      label: (e) => e.desc,
    );
    if (res == null) return;
    await _writeBrotherValue(switch (cause) {
      FullscreenExitCause.manual => OrientationKeys.brotherWindowedManualResume,
      FullscreenExitCause.playbackAuto =>
        OrientationKeys.brotherWindowedPlaybackResume,
      FullscreenExitCause.orientation =>
        OrientationKeys.brotherWindowedOrientationResume,
    }, res.index);
  }

  List<Widget> _brotherWindowedSpecial(ColorScheme cs) {
    final overrideMask = OrientationPref.brotherWindowedResumeOverrideMask;
    return [
      _broGroup(cs, [
        SwitchListTile(
          title: const Text('旋转自动进入全屏'),
          value: OrientationPref.brotherLandscapeEnter,
          onChanged: (value) =>
              _writeBrotherValue(OrientationKeys.brotherLandscapeEnter, value),
        ),
        _indent([
          _selectTile(
            title: '进入全屏的触发条件',
            subtitle: _triggerTargetMaskLabel(
              OrientationPref.brotherEnterTargetMask,
            ),
            onTap: () => _editTriggerTargetMask(
              OrientationKeys.brotherEnterTargetMask,
              OrientationPref.brotherEnterTargetMask,
              '进入全屏的触发条件\n（视频 × 设备姿态）',
            ),
          ),
          _selectTile(
            title: '判断旋转进入所用的信号',
            subtitle: _signalMaskLabel(OrientationPref.brotherEnterSignalMask),
            onTap: () => _editSignalMask(
              OrientationKeys.brotherEnterSignalMask,
              OrientationPref.brotherEnterSignalMask,
              '判断方向触发进入所用的信号',
            ),
          ),
          _selectTile(
            title: '进入全屏至少需满足的信号数',
            subtitle: '${OrientationPref.brotherEnterSignalRequired}',
            onTap: () => _editRequiredCount(
              OrientationKeys.brotherEnterSignalRequired,
              OrientationPref.brotherEnterSignalRequired,
              '进入全屏至少需满足的信号数',
            ),
          ),
          _manualExitVetoTile(),
        ]),
      ]),
      _broGroup(cs, [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text('从全屏返回时，可按退出原因分别指定方向，覆盖上面的「从下级页面返回时的方向」。'),
        ),
        _brotherBitSwitch(
          title: '手动退出：单独指定返回方向',
          key: OrientationKeys.brotherWindowedResumeOverrideMask,
          current: overrideMask,
          bit: FullscreenExitCauseMask.manual,
        ),
        _indent([
          _selectTile(
            title: '手动退出后的方向',
            subtitle:
                '${OrientationPref.brotherWindowedManualResume.desc}${overrideMask & FullscreenExitCauseMask.manual == 0 ? '（未启用，沿用上面的设置）' : ''}',
            onTap: () => _editBrotherResumeOverride(
              FullscreenExitCause.manual,
              OrientationPref.brotherWindowedManualResume,
              '手动退出后的方向',
            ),
          ),
        ]),
        _subDivider(cs),
        _brotherBitSwitch(
          title: '播放自动退出：单独指定返回方向',
          key: OrientationKeys.brotherWindowedResumeOverrideMask,
          current: overrideMask,
          bit: FullscreenExitCauseMask.playbackAuto,
        ),
        _indent([
          _selectTile(
            title: '播放自动退出后的方向',
            subtitle:
                '${OrientationPref.brotherWindowedPlaybackResume.desc}${overrideMask & FullscreenExitCauseMask.playbackAuto == 0 ? '（未启用，沿用上面的设置）' : ''}',
            onTap: () => _editBrotherResumeOverride(
              FullscreenExitCause.playbackAuto,
              OrientationPref.brotherWindowedPlaybackResume,
              '播放自动退出后的方向',
            ),
          ),
        ]),
        _subDivider(cs),
        _brotherBitSwitch(
          title: '方向触发退出：单独指定返回方向',
          key: OrientationKeys.brotherWindowedResumeOverrideMask,
          current: overrideMask,
          bit: FullscreenExitCauseMask.orientation,
        ),
        _indent([
          _selectTile(
            title: '方向触发退出后的方向',
            subtitle:
                '${OrientationPref.brotherWindowedOrientationResume.desc}${overrideMask & FullscreenExitCauseMask.orientation == 0 ? '（未启用，沿用上面的设置）' : ''}',
            onTap: () => _editBrotherResumeOverride(
              FullscreenExitCause.orientation,
              OrientationPref.brotherWindowedOrientationResume,
              '方向触发退出后的方向',
            ),
          ),
        ]),
      ]),
    ];
  }

  List<Widget> _brotherFullscreenSpecial(ColorScheme cs) {
    final enterMask = OrientationPref.brotherFullscreenEnterOverrideMask;
    final exitCauses = OrientationPref.brotherAutoExitCauses;
    return [
      _broGroup(cs, [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text('进入全屏时，可按进入原因分别指定方向，覆盖上面的「进入这个阶段时的方向」。'),
        ),
        _brotherBitSwitch(
          title: '手动进入：单独指定方向',
          key: OrientationKeys.brotherFullscreenEnterOverrideMask,
          current: enterMask,
          bit: FullscreenEntryCauseMask.manual,
        ),
        _indent([
          _selectTile(
            title: '手动进入全屏时的方向',
            subtitle:
                '${OrientationPref.brotherFullscreenManualEnter.desc}${enterMask & FullscreenEntryCauseMask.manual == 0 ? '（未启用，沿用上面的设置）' : ''}',
            onTap: () => _editBrotherEntryOverride(
              FullscreenEntryCause.manual,
              OrientationPref.brotherFullscreenManualEnter,
              '手动进入全屏时的方向',
            ),
          ),
        ]),
        _subDivider(cs),
        _brotherBitSwitch(
          title: '播放自动进入：单独指定方向',
          key: OrientationKeys.brotherFullscreenEnterOverrideMask,
          current: enterMask,
          bit: FullscreenEntryCauseMask.playbackAuto,
        ),
        _indent([
          _selectTile(
            title: '播放自动进入全屏时的方向',
            subtitle:
                '${OrientationPref.brotherFullscreenPlaybackEnter.desc}${enterMask & FullscreenEntryCauseMask.playbackAuto == 0 ? '（未启用，沿用上面的设置）' : ''}',
            onTap: () => _editBrotherEntryOverride(
              FullscreenEntryCause.playbackAuto,
              OrientationPref.brotherFullscreenPlaybackEnter,
              '播放自动进入全屏时的方向',
            ),
          ),
        ]),
        _subDivider(cs),
        _brotherBitSwitch(
          title: '方向触发进入：单独指定方向',
          key: OrientationKeys.brotherFullscreenEnterOverrideMask,
          current: enterMask,
          bit: FullscreenEntryCauseMask.orientation,
        ),
        _indent([
          _selectTile(
            title: '方向触发进入全屏时的方向',
            subtitle:
                '${OrientationPref.brotherFullscreenOrientationEnter.desc}${enterMask & FullscreenEntryCauseMask.orientation == 0 ? '（未启用，沿用上面的设置）' : ''}',
            onTap: () => _editBrotherEntryOverride(
              FullscreenEntryCause.orientation,
              OrientationPref.brotherFullscreenOrientationEnter,
              '方向触发进入全屏时的方向',
            ),
          ),
        ]),
      ]),
      _broGroup(cs, [
        SwitchListTile(
          title: const Text('方向触发自动退出全屏'),
          value: OrientationPref.brotherPortraitExit,
          onChanged: (value) =>
              _writeBrotherValue(OrientationKeys.brotherPortraitExit, value),
        ),
        _indent([
          _selectTile(
            title: '退出全屏的触发条件',
            subtitle: _triggerTargetMaskLabel(
              OrientationPref.brotherExitTargetMask,
            ),
            onTap: () => _editTriggerTargetMask(
              OrientationKeys.brotherExitTargetMask,
              OrientationPref.brotherExitTargetMask,
              '退出全屏的触发条件\n（视频 × 设备姿态）',
            ),
          ),
          _selectTile(
            title: '判断方向触发退出所用的信号',
            subtitle: _signalMaskLabel(OrientationPref.brotherExitSignalMask),
            onTap: () => _editSignalMask(
              OrientationKeys.brotherExitSignalMask,
              OrientationPref.brotherExitSignalMask,
              '判断方向触发退出所用的信号',
            ),
          ),
          _selectTile(
            title: '退出全屏至少需满足的信号数',
            subtitle: '${OrientationPref.brotherExitSignalRequired}',
            onTap: () => _editRequiredCount(
              OrientationKeys.brotherExitSignalRequired,
              OrientationPref.brotherExitSignalRequired,
              '退出全屏至少需满足的信号数',
            ),
          ),
        ]),
        _subDivider(cs),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 2),
          child: Text('竖置自动退出仅对以下方式进入的全屏生效：'),
        ),
        _indent([
          _brotherBitSwitch(
            title: '手动进入的全屏',
            key: OrientationKeys.brotherAutoExitCauses,
            current: exitCauses,
            bit: FullscreenEntryCauseMask.manual,
          ),
          _brotherBitSwitch(
            title: '播放自动进入的全屏',
            key: OrientationKeys.brotherAutoExitCauses,
            current: exitCauses,
            bit: FullscreenEntryCauseMask.playbackAuto,
          ),
          _brotherBitSwitch(
            title: '方向触发进入的全屏',
            key: OrientationKeys.brotherAutoExitCauses,
            current: exitCauses,
            bit: FullscreenEntryCauseMask.orientation,
          ),
        ]),
        _nestedBox(cs, [
          _selectTile(
            title: '手动进入的全屏：触发几次才自动退出',
            subtitle: OrientationPref.brotherManualExitConfirmations == 0
                ? '关闭'
                : '${OrientationPref.brotherManualExitConfirmations} 次',
            onTap: () async {
              final res = await _nonNegativeIntDialog(
                title: '手动进入的全屏：触发几次才自动退出',
                initial: OrientationPref.brotherManualExitConfirmations,
                helper: '0 表示和其他全屏一样，到达目标姿态就退出；填 N 表示要「转开再转回来」N 次才退出，防止躺着看时误退',
              );
              if (res != null) {
                await _writeBrotherValue(
                  OrientationKeys.brotherManualExitConfirmations,
                  res,
                );
              }
            },
          ),
          _selectTile(
            title: '手动进入的全屏：退出确认所用的信号',
            subtitle: _signalMaskLabel(
              OrientationPref.brotherManualExitSignalMask,
            ),
            onTap: () => _editSignalMask(
              OrientationKeys.brotherManualExitSignalMask,
              OrientationPref.brotherManualExitSignalMask,
              '手动进入的全屏：触发退出所用的信号',
            ),
          ),
          _selectTile(
            title: '手动进入的全屏：判断竖置至少需满足的信号数',
            subtitle: '${OrientationPref.brotherManualExitSignalRequired}',
            onTap: () => _editRequiredCount(
              OrientationKeys.brotherManualExitSignalRequired,
              OrientationPref.brotherManualExitSignalRequired,
              '手动进入的全屏：判断竖置至少需满足的信号数',
            ),
          ),
        ]),
      ]),
    ];
  }

  bool get _advancedUsesGravity =>
      OrientationPref.advancedEnterTriggerSource !=
          OrientationTriggerSource.system ||
      OrientationPref.advancedExitTriggerSource !=
          OrientationTriggerSource.system ||
      OrientationPref.advancedFullScreenRotationSource ==
          FullScreenRotationSource.appGravity;

  Widget _gravityAdvancedTile(String subtitle) => _selectTile(
    title: 'APP 重力传感器高级参数',
    subtitle: subtitle,
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const GravitySensorSettingsPage(),
      ),
    ),
  );

  List<Widget> _brotherSettings(ColorScheme cs) => [
    _section('哥哥科技模式'),
    const Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Text(
        '三个阶段一层套一层，由外到内是：APP 普通页面、视频非全屏、视频全屏，共用同一套选项：'
        '进入时的方向、从下级返回时的方向、运行期间的旋转方式。'
        '系统无法原生实现的组合也按您的选择执行，不会被自动改写。'
        '架构设定：哥哥科技，数学分析：Chat模式GPT6，文案定版：Opus姐姐，安卓底层理解&知识：Gemini氩喵，UI：Sonnet 5.6',
      ),
    ),
    Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<BrotherOrientationPhase>(
          showSelectedIcon: false,
          style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          segments: const [
            ButtonSegment<BrotherOrientationPhase>(
              value: BrotherOrientationPhase.app,
              label: Text('APP 普通页面'),
            ),
            ButtonSegment<BrotherOrientationPhase>(
              value: BrotherOrientationPhase.windowed,
              label: Text('视频非全屏'),
            ),
            ButtonSegment<BrotherOrientationPhase>(
              value: BrotherOrientationPhase.fullscreen,
              label: Text('视频全屏'),
            ),
          ],
          selected: {_brotherPhase},
          onSelectionChanged: (sel) {
            if (mounted && sel.first != _brotherPhase) {
              setState(() => _brotherPhase = sel.first);
            }
          },
        ),
      ),
    ),
    ..._brotherPhaseTemplate(cs),
    if (_brotherPhase == BrotherOrientationPhase.windowed)
      ..._brotherWindowedSpecial(cs),
    if (_brotherPhase == BrotherOrientationPhase.fullscreen)
      ..._brotherFullscreenSpecial(cs),
    Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
          border: Border.all(
            color: cs.primary.withValues(alpha: 0.32),
            width: 1,
          ),
          borderRadius: const BorderRadius.all(Radius.circular(10)),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(9)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.08),
                  border: Border(
                    bottom: BorderSide(
                      color: cs.primary.withValues(alpha: 0.16),
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '性能诊断',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: cs.primary,
                        ),
                      ),
                      Text(
                        '只读 · 当前配置明细',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SelectableText(
                  BrotherOrientationDiagnostics.describe(
                    BrotherDiagnosticsCompiler.compile(
                      OrientationPolicy.brotherPlan,
                    ),
                  ),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    // 故意不做平台防呆：iOS 用户要是自己非要在哥哥科技底下把“当前手机是安卓 14+”强行打开，那后果自负。
    Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: cs.outlineVariant, width: 1),
          borderRadius: const BorderRadius.all(Radius.circular(10)),
        ),
        child: SwitchListTile(
          title: const Text('按安卓 14+ 处理'),
          subtitle: const Text('默认按手机真实版本；关掉可模拟安卓 14 以下（全局生效）'),
          value: OrientationPref.android14Plus,
          onChanged: (v) async {
            await BrotherOrientationConfig.storage.put(
              OrientationKeys.android14Plus,
              v,
            );
            await OrientationPolicy.compile();
            if (mounted) setState(() {});
          },
        ),
      ),
    ),
  ];

  static const List<WindowedPlayerRotationMode> _simpleWindowedModes = [
    WindowedPlayerRotationMode.keepCurrent,
    WindowedPlayerRotationMode.followSystem,
    WindowedPlayerRotationMode.alwaysAuto,
  ];

  Widget _simpleWindowedRotationLabel(
    WindowedPlayerRotationMode mode, {
    TextStyle? style,
  }) => switch (mode) {
    WindowedPlayerRotationMode.followSystem => Text.rich(
      TextSpan(
        style: style,
        children: const [
          TextSpan(text: '提示（跟随系统旋转锁，部分机型将在左下角弹出 '),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(Icons.screen_rotation, size: 16),
          ),
          TextSpan(text: ' 提示）'),
        ],
      ),
    ),
    WindowedPlayerRotationMode.alwaysAuto => Text(
      '始终（一直开启自动感应全屏）',
      style: style,
    ),
    _ => Text('关闭（永不自动旋转）', style: style),
  };

  Future<void> _selectSimpleWindowedRotation() async {
    final current = OrientationPref.windowedPlayerRotationMode;
    final res = await showDialog<WindowedPlayerRotationMode>(
      context: context,
      builder: (context) => BrotherSelectDialog<WindowedPlayerRotationMode>(
        title: '视频页是否跟随重力转屏、全屏？',
        value: current == WindowedPlayerRotationMode.inheritApp
            ? WindowedPlayerRotationMode.keepCurrent
            : current,
        values: const [
          (WindowedPlayerRotationMode.keepCurrent, '关闭（永不自动旋转）'),
          (
            WindowedPlayerRotationMode.followSystem,
            '提示（跟随系统旋转锁，部分机型将在左下角弹出提示）',
          ),
          (WindowedPlayerRotationMode.alwaysAuto, '始终（一直开启自动感应全屏）'),
        ],
        titleBuilder: (context, i) => _simpleWindowedRotationLabel(
          _simpleWindowedModes[i],
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
    if (res == null) return;
    await BrotherOrientationConfig.storage.put(
      OrientationKeys.windowedPlayerRotationMode,
      res.index,
    );
    await OrientationPolicy.compile();
    await OrientationPolicy.restoreApp();
    if (mounted) setState(() {});
  }

  Widget _blueGroup(ColorScheme cs, List<Widget> children) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(
          color: cs.primary.withValues(alpha: 0.42),
          width: 1.1,
        ),
        borderRadius: const BorderRadius.all(Radius.circular(14)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(13)),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    ),
  );

  Widget _subDivider(ColorScheme cs) => Divider(
    height: 1,
    thickness: 0.9,
    indent: 16,
    endIndent: 16,
    color: cs.tertiary.withValues(alpha: 0.38),
  );

  Widget _nestedBox(ColorScheme cs, List<Widget> children) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
        border: Border.all(
          color: cs.primary.withValues(alpha: 0.25),
          width: 0.9,
        ),
        borderRadius: const BorderRadius.all(Radius.circular(10)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(9)),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    ),
  );

  Widget _manualVirtualLockTile() => BrotherSwitchItem(
    large: true,
    title: '应用内虚拟旋转锁',
    subtitle: '开启后当作系统旋转锁开着，只影响本应用',
    setKey: OrientationKeys.manualVirtualLock,
    defaultVal: OrientationPref.manualVirtualLock,
    onChanged: (_) async {
      await OrientationPolicy.compile();
      await OrientationPolicy.restoreApp();
    },
  );

  List<Widget> _simpleSettings(ColorScheme cs) => [
    _section('简单配置'),
    _blueGroup(cs, [
      _selectTile(
        title: 'APP 初始方向',
        subtitle: OrientationPref.appInitialOrientation.desc,
        onTap: () => _select(
          title: 'APP 初始方向',
          value: OrientationPref.appInitialOrientation,
          values: AppInitialOrientation.values,
          key: OrientationKeys.appInitialOrientation,
          label: (e) => e.desc,
        ),
      ),
      _selectTile(
        title: 'APP 运行期间的旋转方式',
        subtitle: OrientationPref.appRotationMode.desc,
        onTap: () => _select(
          title: 'APP 运行期间的旋转方式',
          value: OrientationPref.appRotationMode,
          values: AppRotationMode.values,
          key: OrientationKeys.appRotationMode,
          label: (e) => e.desc,
        ),
      ),
    ]),
    _blueGroup(cs, [
      ListTile(
        title: const Text('视频页是否跟随重力转屏、全屏？'),
        subtitle: _simpleWindowedRotationLabel(
          OrientationPref.windowedPlayerRotationMode,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: _selectSimpleWindowedRotation,
      ),
      _selectTile(
        title: '手机横竖时自动进出全屏',
        subtitle: OrientationPref.orientationFullscreenTrigger.desc,
        onTap: () => _select(
          title: '手机横竖时自动进出全屏',
          value: OrientationPref.orientationFullscreenTrigger,
          values: OrientationFullscreenTrigger.values,
          key: OrientationKeys.orientationFullscreenTrigger,
          label: (e) => e.desc,
        ),
      ),
      _subDivider(cs),
      _selectTile(
        title: '进入全屏时方向',
        subtitle: OrientationPref.fullScreenMode.desc,
        onTap: () => _select(
          title: '进入全屏时方向',
          value: OrientationPref.fullScreenMode,
          values: FullScreenMode.values
              .where((e) => e != FullScreenMode.gravity)
              .toList(growable: false),
          key: OrientationKeys.fullScreenMode,
          label: (e) => e.desc,
        ),
      ),
      _selectTile(
        title: '全屏期间的旋转方式',
        subtitle: OrientationPref.fullScreenRotationSource.desc,
        onTap: () => _select(
          title: '全屏期间的旋转方式',
          value: OrientationPref.fullScreenRotationSource,
          values: const [
            FullScreenRotationSource.followWindowed,
            FullScreenRotationSource.keepCurrent,
            FullScreenRotationSource.followSystem,
            FullScreenRotationSource.alwaysAuto,
            FullScreenRotationSource.appGravity,
          ],
          key: OrientationKeys.fullScreenRotationSource,
          label: (e) => e.desc,
        ),
      ),
      _selectTile(
        title: '全屏期间允许方向',
        subtitle: OrientationPref.fullScreenAllowedOrientation.desc,
        onTap: () => _select(
          title: '全屏期间允许方向',
          value: OrientationPref.fullScreenAllowedOrientation,
          values: FullScreenAllowedOrientation.values,
          key: OrientationKeys.fullScreenAllowedOrientation,
          label: (e) => e.desc,
        ),
      ),
      _subDivider(cs),
      _nestedBox(cs, [
        _selectTile(
          title: '判断手机横竖所用的信号',
          subtitle: OrientationPref.orientationTriggerSource.desc,
          onTap: () => _select(
            title: '判断手机横竖所用的信号',
            value: OrientationPref.orientationTriggerSource,
            values: OrientationTriggerSource.values,
            key: OrientationKeys.orientationTriggerSource,
            label: (e) => e.desc,
          ),
        ),
        BrotherSwitchItem(
          title: 'APP重力传感器遵守系统旋转锁定',
          setKey: OrientationKeys.gravityFollowSystemLock,
          defaultVal: OrientationPref.gravityFollowSystemLock,
          onChanged: (_) => OrientationPolicy.compile(),
        ),
        _selectTile(
          title: 'APP 重力判定横竖的倾斜角度',
          subtitle: '当前：${OrientationPref.angleDegrees}°',
          onTap: () => _showAngleDegreesDialog(
            key: OrientationKeys.angleDegrees,
            value: OrientationPref.angleDegrees,
          ),
        ),
      ]),
    ]),
    _blueGroup(cs, [
      _selectTile(
        title: '退出全屏后的方向',
        subtitle: OrientationPref.exitOrientationMode.desc,
        onTap: () => _select(
          title: '退出全屏后的方向',
          value: OrientationPref.exitOrientationMode,
          values: ExitOrientationMode.values,
          key: OrientationKeys.exitOrientationMode,
          label: (e) => e.desc,
        ),
      ),
      _manualExitVetoTile(),
    ]),
    _manualVirtualLockTile(),
  ];

  List<Widget> _advancedSettings(ColorScheme cs) => [
    _section('高级配置'),
    const Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text('高级配置和简单配置各存各的，改一边不影响另一边。部分设置要重新进入播放器或下次启动后才生效。'),
    ),
    _blueGroup(cs, [
      _selectTile(
        title: 'APP 初始方向',
        subtitle: OrientationPref.advancedAppInitialOrientation.desc,
        onTap: () => _select(
          title: 'APP 初始方向',
          value: OrientationPref.advancedAppInitialOrientation,
          values: AppInitialOrientation.values,
          key: OrientationKeys.advancedAppInitialOrientation,
          label: (e) => e.desc,
        ),
      ),
      _selectTile(
        title: 'APP 运行期间的旋转方式',
        subtitle: OrientationPref.advancedAppRotationMode.desc,
        onTap: () => _select(
          title: 'APP 运行期间的旋转方式',
          value: OrientationPref.advancedAppRotationMode,
          values: AppRotationMode.values,
          key: OrientationKeys.advancedAppRotationMode,
          label: (e) => e.desc,
        ),
      ),
    ]),
    _blueGroup(cs, [
      _selectTile(
        title: '视频非全屏时的旋转方式',
        subtitle: OrientationPref.advancedWindowedPlayerRotationMode.desc,
        onTap: () => _select(
          title: '视频非全屏时的旋转方式',
          value: OrientationPref.advancedWindowedPlayerRotationMode,
          values: WindowedPlayerRotationMode.values,
          key: OrientationKeys.advancedWindowedPlayerRotationMode,
          label: (e) => e.desc,
        ),
      ),
      BrotherSwitchItem(
        large: true,
        title: '横置时自动进入全屏',
        setKey: OrientationKeys.advancedLandscapeEnter,
        defaultVal: OrientationPref.advancedLandscapeEnter,
        onChanged: (_) => OrientationPolicy.compile(),
      ),
      BrotherSwitchItem(
        large: true,
        title: '竖置时自动退出全屏',
        setKey: OrientationKeys.advancedPortraitExit,
        defaultVal: OrientationPref.advancedPortraitExit,
        onChanged: (_) => OrientationPolicy.compile(),
      ),
      _selectTile(
        title: '自动进出全屏适用的视频',
        subtitle: OrientationPref.advancedTriggerContent.desc,
        onTap: () => _select(
          title: '自动进出全屏适用的视频',
          value: OrientationPref.advancedTriggerContent,
          values: OrientationTriggerContent.values,
          key: OrientationKeys.advancedTriggerContent,
          label: (e) => e.desc,
        ),
      ),
      _subDivider(cs),
      _selectTile(
        title: '手动进入全屏时的方向',
        subtitle: OrientationPref.advancedManualEntryOrientation.desc,
        onTap: () => _select(
          title: '手动进入全屏时的方向',
          value: OrientationPref.advancedManualEntryOrientation,
          values: EntryOrientationPolicy.values
              .where((e) => e != EntryOrientationPolicy.triggerDirection)
              .toList(growable: false),
          key: OrientationKeys.advancedManualEntryOrientation,
          label: (e) => e.desc,
        ),
      ),
      _selectTile(
        title: '播放自动进入全屏时的方向',
        subtitle: OrientationPref.advancedAutoEntryOrientation.desc,
        onTap: () => _select(
          title: '播放自动进入全屏时的方向',
          value: OrientationPref.advancedAutoEntryOrientation,
          values: EntryOrientationPolicy.values
              .where((e) => e != EntryOrientationPolicy.triggerDirection)
              .toList(growable: false),
          key: OrientationKeys.advancedAutoEntryOrientation,
          label: (e) => e.desc,
        ),
      ),
      _selectTile(
        title: '方向触发进入全屏时的方向',
        subtitle: OrientationPref.advancedOrientationEntryOrientation.desc,
        onTap: () => _select(
          title: '方向触发进入全屏时的方向',
          value: OrientationPref.advancedOrientationEntryOrientation,
          values: EntryOrientationPolicy.values,
          key: OrientationKeys.advancedOrientationEntryOrientation,
          label: (e) => e.desc,
        ),
      ),
      _selectTile(
        title: '全屏期间的旋转方式',
        subtitle: OrientationPref.advancedFullScreenRotationSource.desc,
        onTap: () => _select(
          title: '全屏期间的旋转方式',
          value: OrientationPref.advancedFullScreenRotationSource,
          values: FullScreenRotationSource.values,
          key: OrientationKeys.advancedFullScreenRotationSource,
          label: (e) => e.desc,
        ),
      ),
      _selectTile(
        title: '全屏期间允许方向',
        subtitle: OrientationPref.advancedFullScreenAllowedOrientation.desc,
        onTap: () => _select(
          title: '全屏期间允许方向',
          value: OrientationPref.advancedFullScreenAllowedOrientation,
          values: FullScreenAllowedOrientation.values,
          key: OrientationKeys.advancedFullScreenAllowedOrientation,
          label: (e) => e.desc,
        ),
      ),
      _subDivider(cs),
      _nestedBox(cs, [
        _selectTile(
          title: '横置进入：判断手机横竖所用的信号',
          subtitle: OrientationPref.advancedEnterTriggerSource.desc,
          onTap: () => _select(
            title: '横置进入：判断手机横竖所用的信号',
            value: OrientationPref.advancedEnterTriggerSource,
            values: OrientationTriggerSource.values,
            key: OrientationKeys.advancedEnterTriggerSource,
            label: (e) => e.desc,
          ),
        ),
        _selectTile(
          title: '竖置退出：判断手机横竖所用的信号',
          subtitle: OrientationPref.advancedExitTriggerSource.desc,
          onTap: () => _select(
            title: '竖置退出：判断手机横竖所用的信号',
            value: OrientationPref.advancedExitTriggerSource,
            values: OrientationTriggerSource.values,
            key: OrientationKeys.advancedExitTriggerSource,
            label: (e) => e.desc,
          ),
        ),
        BrotherSwitchItem(
          title: 'APP重力传感器遵守系统旋转锁定',
          setKey: OrientationKeys.advancedGravityFollowSystemLock,
          defaultVal: OrientationPref.advancedGravityFollowSystemLock,
          onChanged: (_) => OrientationPolicy.compile(),
        ),
        _selectTile(
          title: 'APP 重力判定横竖的倾斜角度',
          subtitle: '当前：${OrientationPref.advancedAngleDegrees}°',
          onTap: () => _showAngleDegreesDialog(
            key: OrientationKeys.advancedAngleDegrees,
            value: OrientationPref.advancedAngleDegrees,
          ),
        ),
        if (Platform.isAndroid && _advancedUsesGravity)
          _gravityAdvancedTile('判定角度、平放识别、采样频率等（全局生效）'),
      ]),
    ]),
    _blueGroup(cs, [
      _selectTile(
        title: '竖置自动退出对哪些全屏生效',
        subtitle: _autoExitCausesLabel(OrientationPref.advancedAutoExitCauses),
        onTap: _showAutoExitCausesDialog,
      ),
      _selectTile(
        title: '手动进入的全屏：竖置几次才自动退出',
        subtitle: OrientationPref.advancedManualExitConfirmations == 0
            ? '关闭'
            : '${OrientationPref.advancedManualExitConfirmations} 次',
        onTap: _showManualExitConfirmationsDialog,
      ),
      _subDivider(cs),
      _selectTile(
        title: '退出全屏后的方向',
        subtitle: OrientationPref.advancedExitOrientationMode.desc,
        onTap: () => _select(
          title: '退出全屏后的方向',
          value: OrientationPref.advancedExitOrientationMode,
          values: ExitOrientationMode.values,
          key: OrientationKeys.advancedExitOrientationMode,
          label: (e) => e.desc,
        ),
      ),
      _manualExitVetoTile(),
    ]),
    _manualVirtualLockTile(),
  ];

  @override
  Widget build(BuildContext context) {
    final mode = OrientationPref.orientationPolicyMode;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('旋转设置'),
        flexibleSpace: widget.appBarActionBuilder == null
            ? null
            : SafeArea(
                bottom: false,
                child: Align(
                  alignment: const Alignment(0.236, 0),
                  child: widget.appBarActionBuilder!(context, () {
                    if (mounted) setState(() => _presetRev++);
                  }),
                ),
              ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Material(
              color: cs.primaryContainer.withValues(alpha: 0.7),
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const BrotherLicensePage(),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.balance_rounded,
                        size: 14,
                        color: cs.onPrimaryContainer,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '哥哥科技',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          key: ValueKey('${OrientationPolicy.activePresetSlot}_$_presetRev'),
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
          ),
          children: [
            BrotherSwitchItem(
              title: '横屏时布局美化',
              subtitle: '横屏时使用宽屏布局',
              setKey: OrientationKeys.horizontalScreen,
              defaultVal: OrientationPref.horizontalScreen,
            ),
            BrotherSwitchItem(
              title: '竖屏播放页移除安全边距',
              subtitle: '与方向模式无关，只影响竖屏时的播放页上沿',
              setKey: OrientationKeys.removeSafeAreaPortrait,
              defaultVal: OrientationPref.removeSafeAreaPortrait,
            ),
            BrotherSwitchItem(
              title: '横屏播放页移除安全边距',
              subtitle: '只影响播放页的横屏和美化布局',
              setKey: OrientationKeys.removeSafeAreaLandscape,
              defaultVal: OrientationPref.removeSafeAreaLandscape,
            ),
            _selectTile(
              title: '方向叠加层（画布旋转 / 底层映射）',
              subtitle: _overlayLabel(OrientationPref.orientationOverlay),
              onTap: _selectOrientationOverlay,
            ),
            ...[
              BrotherSwitchItem(
                title: '播放器控件锁同时锁定方向',
                subtitle: '关闭后，锁定播放器控件不会禁止屏幕继续旋转',
                setKey: OrientationKeys.controlsLockOrientation,
                defaultVal: OrientationPref.controlsLockOrientation,
                onChanged: (_) => OrientationPolicy.compile(),
              ),
              ListTile(
                title: const Text('隐藏顶部状态栏'),
                subtitle: const Text('点左侧进入系统栏高级设置，点右侧直接开关'),
                // 故意不等二级页返回再 setState：别那么心急，心急吃不了热豆腐，退出重进自然就同步了，没必要为这点瞬时回显添代码。
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const SystemBarSettingsPage(),
                  ),
                ),
                trailing: brotherSmallSwitch(
                  value: OrientationPref.hideStatusBar,
                  onChanged: (v) async {
                    await BrotherOrientationConfig.storage.put(
                      OrientationKeys.hideStatusBar,
                      v,
                    );
                    await OrientationPolicy.compile();
                    if (mounted) setState(() {});
                  },
                ),
              ),
              ListTile(
                title: Text(Platform.isAndroid ? '底部导航栏' : '底部横条'),
                trailing: Platform.isAndroid
                    ? SegmentedButton<int>(
                        showSelectedIcon: false,
                        multiSelectionEnabled: true,
                        emptySelectionAllowed: true,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: WidgetStatePropertyAll(
                            EdgeInsets.symmetric(horizontal: 10),
                          ),
                        ),
                        segments: [
                          ButtonSegment<int>(
                            value: 0,
                            label: Text(OrientationPref.hideNavBar ? '开' : '关'),
                          ),
                          const ButtonSegment<int>(value: 1, label: Text('常规')),
                          const ButtonSegment<int>(value: 2, label: Text('沉浸')),
                        ],
                        selected: {
                          if (!OrientationPref.hideNavBar)
                            0
                          else if (OrientationPref.androidSystemBarsBehavior ==
                              1)
                            1
                          else if (OrientationPref.androidSystemBarsBehavior ==
                              2)
                            2,
                        },
                        onSelectionChanged: (sel) async {
                          final hideNav = OrientationPref.hideNavBar;
                          final toggleNav = sel.contains(0) == hideNav;
                          await BrotherOrientationConfig.storage.put(
                            toggleNav
                                ? OrientationKeys.navBarMode
                                : OrientationKeys.androidSystemBarsBehavior,
                            toggleNav
                                ? (hideNav ? 0 : 1)
                                : sel.contains(1) !=
                                      (hideNav &&
                                          OrientationPref
                                                  .androidSystemBarsBehavior ==
                                              1)
                                ? 1
                                : 2,
                          );
                          await OrientationPolicy.compile();
                          if (mounted) setState(() {});
                        },
                      )
                    : SegmentedButton<int>(
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: WidgetStatePropertyAll(
                            EdgeInsets.symmetric(horizontal: 10),
                          ),
                        ),
                        segments: const [
                          ButtonSegment<int>(value: 0, label: Text('关')),
                          ButtonSegment<int>(value: 1, label: Text('淡出')),
                          ButtonSegment<int>(value: 2, label: Text('防误触')),
                        ],
                        selected: {OrientationPref.hideNavBarMode},
                        onSelectionChanged: (sel) async {
                          await BrotherOrientationConfig.storage.put(
                            OrientationKeys.navBarMode,
                            sel.first,
                          );
                          await OrientationPolicy.compile();
                          if (mounted) setState(() {});
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (
                      var slot = 0;
                      slot < OrientationPolicy.presetSlotCount;
                      slot++
                    )
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                        label: Text(
                          (OrientationPref.bedMode == 3 ||
                                      OrientationPref.bedMode == 4) &&
                                  OrientationPolicy.scheduledPresetSlot == slot
                              ? '${_slotName(slot)}（生效中）'
                              : _slotName(slot),
                        ),
                        selected: OrientationPolicy.activePresetSlot == slot,
                        onSelected: (selected) async {
                          if (!selected ||
                              OrientationPolicy.activePresetSlot == slot) {
                            return;
                          }
                          await OrientationPolicy.selectPresetSlot(slot);
                          if (mounted) setState(() => _presetRev++);
                        },
                      ),
                    IconButton(
                      onPressed: _copyFromOtherSlot,
                      tooltip: '复制到当前槽位 / 从零开始',
                      icon: const Icon(Icons.content_copy_outlined, size: 18),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                    ),
                  ],
                ),
              ),
              _selectTile(
                title: '被窝模式',
                subtitle: switch (OrientationPref.bedMode) {
                  1 =>
                    '${_hhmm(OrientationPref.bedStart)} 到 ${_hhmm(OrientationPref.bedEnd)} 把系统旋转锁当作开着，重力感应不转屏',
                  2 => '系统深色时把系统旋转锁当作开着，重力感应不转屏',
                  3 =>
                    '${_hhmm(OrientationPref.bedStart)} 到 ${_hhmm(OrientationPref.bedEnd)} 切到${_slotName(OrientationPref.bedNightSlot)}，其余时段用${_slotName(OrientationPref.bedDaySlot)}',
                  4 =>
                    '系统深色切到${_slotName(OrientationPref.bedNightSlot)}，浅色用${_slotName(OrientationPref.bedDaySlot)}',
                  _ => '关',
                },
                onTap: _selectBedMode,
              ),
              if (OrientationPref.bedMode == 3 ||
                  OrientationPref.bedMode == 4) ...[
                _selectTile(
                  title: OrientationPref.bedMode == 3
                      ? '其余时段使用的槽位'
                      : '系统浅色使用的槽位',
                  subtitle: _slotName(OrientationPref.bedDaySlot),
                  onTap: () => _selectAutoSlot(
                    title: OrientationPref.bedMode == 3
                        ? '其余时段使用的槽位'
                        : '系统浅色使用的槽位',
                    key: OrientationKeys.bedDaySlot,
                    current: OrientationPref.bedDaySlot,
                  ),
                ),
                _selectTile(
                  title: OrientationPref.bedMode == 3
                      ? '被窝时段使用的槽位'
                      : '系统深色使用的槽位',
                  subtitle: _slotName(OrientationPref.bedNightSlot),
                  onTap: () => _selectAutoSlot(
                    title: OrientationPref.bedMode == 3
                        ? '被窝时段使用的槽位'
                        : '系统深色使用的槽位',
                    key: OrientationKeys.bedNightSlot,
                    current: OrientationPref.bedNightSlot,
                  ),
                ),
              ],
              _selectTile(
                title: '最终允许的方向',
                subtitle: OrientationPref.finalDirectionMask == 0
                    ? '关闭'
                    : [
                        if (OrientationPref.finalDirectionMask &
                                OrientationMask.portraitUp !=
                            0)
                          '正竖',
                        if (OrientationPref.finalDirectionMask &
                                OrientationMask.portraitDown !=
                            0)
                          '倒竖',
                        if (OrientationPref.finalDirectionMask &
                                OrientationMask.landscapeLeft !=
                            0)
                          '左横',
                        if (OrientationPref.finalDirectionMask &
                                OrientationMask.landscapeRight !=
                            0)
                          '右横',
                      ].join('、'),
                onTap: _showFinalDirectionMaskDialog,
              ),
              _selectTile(
                title: '方向配置模式',
                subtitle: mode.desc,
                onTap: () => _select(
                  title: '方向配置模式',
                  value: mode,
                  values: OrientationPolicyMode.values,
                  key: OrientationKeys.orientationPolicyMode,
                  label: (e) => e.desc,
                ),
              ),
              const Divider(),
              if (widget.firstRunBuilder != null &&
                  BrotherOrientationConfig.storage.get(
                        OrientationSettingsPage.guideDoneKey,
                      ) !=
                      true)
                widget.firstRunBuilder!(context, _finishGuide)
              else
                ...switch (mode) {
                  OrientationPolicyMode.simple => _simpleSettings(cs),
                  OrientationPolicyMode.advanced => _advancedSettings(cs),
                  OrientationPolicyMode.brotherTech => _brotherSettings(cs),
                },
            ],
          ],
        ),
      ),
    );
  }
}
