// ignore_for_file: deprecated_member_use
import 'dart:math' as math;

import 'package:bro_rotate/src/gravity_sensor_config.dart';
import 'package:bro_rotate/src/orientation_platform.dart';
import 'package:bro_rotate/src/ui/setting_widgets.dart';
import 'package:flutter/material.dart';

const _degToRad = math.pi / 180.0;
const _radToDeg = 180.0 / math.pi;

const _flatModeLabels = <int, String>{
  0: '关闭（平放保持原方向）',
  1: '平放时才启动（推荐，省电）',
  2: '监听期间常驻（无预热延迟，持续耗陀螺仪电）',
};

String _fmt(double v) {
  if (!v.isFinite) return v.toString();
  final s = double.parse(v.toStringAsPrecision(7)).toString();
  final trimmed = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  return trimmed == '-0' ? '0' : trimmed;
}

Future<double?> showGravityNumberDialog(
  BuildContext context, {
  required String title,
  required double value,
  required double sliderMin,
  required double sliderMax,
  int? divisions,
  int sliderDecimals = 0,
  bool integer = false,
  String suffix = '',
  String? hint,
}) => showDialog<double>(
  context: context,
  builder: (_) => _GravityNumberDialog(
    title: title,
    value: value,
    sliderMin: sliderMin,
    sliderMax: sliderMax,
    divisions: divisions,
    sliderDecimals: sliderDecimals,
    integer: integer,
    suffix: suffix,
    hint: hint,
  ),
);

class _GravityNumberDialog extends StatefulWidget {
  const _GravityNumberDialog({
    required this.title,
    required this.value,
    required this.sliderMin,
    required this.sliderMax,
    required this.divisions,
    required this.sliderDecimals,
    required this.integer,
    required this.suffix,
    required this.hint,
  });

  final String title;
  final double value;
  final double sliderMin;
  final double sliderMax;
  final int? divisions;
  final int sliderDecimals;
  final bool integer;
  final String suffix;
  final String? hint;

  @override
  State<_GravityNumberDialog> createState() => _GravityNumberDialogState();
}

class _GravityNumberDialogState extends State<_GravityNumberDialog> {
  late double _value;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
    _controller = TextEditingController(
      text: widget.integer
          ? widget.value.round().toString()
          : _fmt(widget.value),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _controller.text.trim();
    final parsed = widget.integer
        ? int.tryParse(text)?.toDouble()
        : double.tryParse(text);
    if (parsed == null) return;
    Navigator.pop(context, parsed);
  }

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    final sliderVal = _value.isFinite
        ? _value.clamp(widget.sliderMin, widget.sliderMax)
        : widget.sliderMin;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Slider(
            value: sliderVal,
            min: widget.sliderMin,
            max: widget.sliderMax,
            divisions: widget.divisions,
            label:
                '${sliderVal.toStringAsFixed(widget.sliderDecimals)}${widget.suffix}',
            onChanged: (v) {
              final rounded = double.parse(
                v.toStringAsFixed(widget.sliderDecimals),
              );
              setState(() {
                _value = rounded;
                _controller.text = widget.integer
                    ? rounded.round().toString()
                    : _fmt(rounded);
              });
            },
          ),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.numberWithOptions(
              signed: true,
              decimal: !widget.integer,
            ),
            decoration: InputDecoration(
              labelText: '设定',
              suffixText: widget.suffix.isEmpty ? null : widget.suffix,
              isDense: true,
            ),
            onChanged: (text) {
              final parsed = double.tryParse(text.trim());
              if (parsed != null) setState(() => _value = parsed);
            },
            onSubmitted: (_) => _confirm(),
          ),
          if (widget.hint != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                widget.hint!,
                style: TextStyle(fontSize: 12, color: outline),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: Navigator.of(context).pop,
          child: Text('取消', style: TextStyle(color: outline)),
        ),
        TextButton(onPressed: _confirm, child: const Text('确定')),
      ],
    );
  }
}

class GravitySensorSettingsPage extends StatefulWidget {
  const GravitySensorSettingsPage({super.key});

  @override
  State<GravitySensorSettingsPage> createState() =>
      _GravitySensorSettingsPageState();
}

class _GravitySensorSettingsPageState extends State<GravitySensorSettingsPage> {
  Future<void> _save(int index, num rawValue) async {
    await GravitySensorConfig.setAt(index, rawValue);
    OrientationPlatform.syncLiveGravityConfig();
    if (mounted) setState(() {});
  }

  Future<void> _editNumber({
    required int index,
    required String title,
    required double current,
    required double min,
    required double max,
    int? divisions,
    int decimals = 0,
    required String suffix,
    required String hint,
    required num Function(double v) toRaw,
  }) async {
    final res = await showGravityNumberDialog(
      context,
      title: title,
      value: current,
      sliderMin: min,
      sliderMax: max,
      divisions: divisions,
      sliderDecimals: decimals,
      suffix: suffix,
      hint: hint,
    );
    if (res != null) await _save(index, toRaw(res));
  }

  Widget _tile(String title, String subtitle, VoidCallback onTap) => ListTile(
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) {
    final c = GravitySensorConfig.raw;
    final flatHystDeg =
        c[GravitySensorConfig.flatHystRad].toDouble() * _radToDeg;
    final flatMode = c[GravitySensorConfig.flatMode].toInt();
    final flatStepDeg =
        c[GravitySensorConfig.flatStepRad].toDouble() * _radToDeg;
    final pauseBg = c[GravitySensorConfig.pauseInBackground].toInt() != 0;
    final accelMs = c[GravitySensorConfig.accelPeriodUs].toDouble() * 0.001;
    final gameMs = c[GravitySensorConfig.gameRotPeriodUs].toDouble() * 0.001;
    final minAccel2 = c[GravitySensorConfig.minTotalAccel2].toDouble();
    final minAccel = minAccel2 < 0
        ? -math.sqrt(-minAccel2)
        : math.sqrt(minAccel2);
    final minYaw2 = c[GravitySensorConfig.minYawProj2].toDouble();
    final minYawDeg =
        (minYaw2 < 0
            ? -math.asin(math.sqrt(-minYaw2).clamp(0.0, 1.0))
            : math.asin(math.sqrt(minYaw2).clamp(0.0, 1.0))) *
        _radToDeg;
    final confirmMs =
        c[GravitySensorConfig.confirmDurationNs].toDouble() * 1e-6;
    final batchMs = c[GravitySensorConfig.batchLatencyUs].toDouble() * 0.001;
    final maxSwingDegPerSec =
        c[GravitySensorConfig.maxSwingRadPerNs].toDouble() * 1e9 * _radToDeg;

    return Scaffold(
      appBar: AppBar(
        title: const Text('APP 重力传感器高级参数'),
        actions: [
          TextButton(
            onPressed: () async {
              await GravitySensorConfig.reset();
              OrientationPlatform.syncLiveGravityConfig();
              if (mounted) setState(() {});
            },
            child: const Text('恢复默认'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 64),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text('三种模式共用，切换槽位不会变。输入不限范围，只在用到 APP 重力传感器时生效。'),
            ),
            _tile(
              '平放判定缓冲角',
              '${_fmt(flatHystDeg)}°',
              () => _editNumber(
                index: GravitySensorConfig.flatHystRad,
                title: '平放进入滞回',
                current: flatHystDeg,
                min: 0,
                max: 30,
                divisions: 30,
                suffix: '°',
                hint: '抬起之后，要放到比判定角度再低这么多，才重新算平放。建议 0°–30°（默认 5°）；设 0° 时停在临界角度，陀螺仪会反复开关。',
                toRaw: (v) => v * _degToRad,
              ),
            ),
            _tile(
              '倾斜四方向捕获半角',
              '${_fmt(math.atan(c[GravitySensorConfig.tanSector].toDouble()) * _radToDeg)}°',
              () => _editNumber(
                index: GravitySensorConfig.tanSector,
                title: '横竖判定范围',
                current:
                    math.atan(c[GravitySensorConfig.tanSector].toDouble()) *
                    _radToDeg,
                min: 5,
                max: 44,
                divisions: 39,
                suffix: '°',
                hint: '倾斜到离某个方向这么多度以内就切过去，两个方向之间是缓冲区，停在里面保持原样。建议 5°–44°（默认 25°）；45° 以上会重叠，重叠处按竖屏算。',
                toRaw: (v) => math.tan(v * _degToRad),
              ),
            ),
            _tile(
              '平放融合传感器模式',
              _flatModeLabels[flatMode] ?? flatMode.toString(),
              () async {
                final res = await showDialog<int>(
                  context: context,
                  builder: (_) => BrotherSelectDialog<int>(
                    title: '平放融合传感器模式',
                    value: flatMode,
                    values: _flatModeLabels.entries
                        .map((e) => (e.key, e.value))
                        .toList(growable: false),
                  ),
                );
                if (res != null) await _save(GravitySensorConfig.flatMode, res);
              },
            ),
            _tile(
              '平放转动切换角',
              '${_fmt(flatStepDeg)}°',
              () => _editNumber(
                index: GravitySensorConfig.flatStepRad,
                title: '平放时转多少度换方向',
                current: flatStepDeg,
                min: 46,
                max: 85,
                divisions: 39,
                suffix: '°',
                hint: '手机平放着转过这么多度，画面换到下一个方向。平放相对基准转够该角度切到下一方向，回切滞回为 2×切换角−90°；\n建议 46°–85°（默认 65°）；45° 以下会来回跳，0° 及以下关闭。',
                toRaw: (v) => v * _degToRad,
              ),
            ),
            SwitchListTile(
              title: const Text('切后台自动暂停重力监听'),
              subtitle: const Text('切到后台就停掉传感器，后台听声音时不费电；分屏和画中画不受影响'),
              value: pauseBg,
              onChanged: (v) =>
                  _save(GravitySensorConfig.pauseInBackground, v ? 1 : 0),
            ),
            _tile(
              '加速度计采样间隔',
              '${_fmt(accelMs)} ms',
              () => _editNumber(
                index: GravitySensorConfig.accelPeriodUs,
                title: '加速度计采样间隔',
                current: accelMs,
                min: 20,
                max: 1000,
                divisions: 98,
                suffix: ' ms',
                hint: '建议 20–1000 ms（默认 200 ms）。填 0 用系统最快档，实际频率看硬件。',
                toRaw: (v) => (v * 1000.0).round(),
              ),
            ),
            _tile(
              '平放融合传感器采样间隔',
              '${_fmt(gameMs)} ms',
              () => _editNumber(
                index: GravitySensorConfig.gameRotPeriodUs,
                title: '平放融合传感器采样间隔',
                current: gameMs,
                min: 20,
                max: 1000,
                divisions: 98,
                suffix: ' ms',
                hint: '建议 20–1000 ms（默认 200 ms），仅 TYPE_GAME_ROTATION_VECTOR 注册时生效。底层直接存为微秒。',
                toRaw: (v) => (v * 1000.0).round(),
              ),
            ),
            _tile(
              '失重忽略阈值',
              '${_fmt(minAccel)} m/s²',
              () => _editNumber(
                index: GravitySensorConfig.minTotalAccel2,
                title: '失重忽略阈值',
                current: minAccel,
                min: 0,
                max: 6,
                divisions: 60,
                decimals: 1,
                suffix: ' m/s²',
                hint: '手机下坠或剧烈颠簸时读数会变小，低于这个值就忽略。建议 0–6 m/s²（默认 1，静止时约 9.81），三轴合加速度低于此值时丢弃该帧，≤ 0 关闭。',
                toRaw: (v) => v * v.abs(),
              ),
            ),
            _tile(
              '近竖直时忽略转动',
              '${_fmt(minYawDeg)}°',
              () => _editNumber(
                index: GravitySensorConfig.minYawProj2,
                title: '平放奇异区屏蔽角',
                current: minYawDeg,
                min: 0,
                max: 30,
                divisions: 30,
                suffix: '°',
                hint: '手机顶部几乎朝天或朝地时，不计算平放转动，机身顶部接近垂直指天或指地时跳过偏航角计算：抬到 80°–90° 左右才会碰到。建议 0°–30°（默认 12°）。',
                toRaw: (v) {
                  final s = math.sin(v * _degToRad);
                  return s * s.abs();
                },
              ),
            ),
            _tile(
              '切换确认持续时间',
              confirmMs == 0 ? '关闭（0 ms）' : '${_fmt(confirmMs)} ms',
              () => _editNumber(
                index: GravitySensorConfig.confirmDurationNs,
                title: '方向稳住多久才切换',
                current: confirmMs,
                min: 0,
                max: 1000,
                divisions: 50,
                suffix: ' ms',
                hint: '建议 0–1000 ms（默认 0 ms 即立即切换）。目标方向需连续保持够久才上报，复用传感器事件时间戳，不额外读系统时钟；≤ 0 关闭。底层直接存为纳秒。',
                toRaw: (v) => (v * 1000000.0).round(),
              ),
            ),
            _tile(
              '甩动角速度上限',
              maxSwingDegPerSec <= 0
                  ? '关闭（0 °/s）'
                  : '${_fmt(maxSwingDegPerSec)} °/s',
              () => _editNumber(
                index: GravitySensorConfig.maxSwingRadPerNs,
                title: '甩得太快时忽略',
                current: maxSwingDegPerSec,
                min: 0,
                max: 360,
                divisions: 72,
                suffix: ' °/s',
                hint: '从左横屏甩到右横屏会途经竖屏，转得比这个速度快就忽略，免得误退全屏；手一停马上生效。建议 60–180 °/s（默认 120），0 及以下关闭。',
                toRaw: (v) => v * _degToRad * 1e-9,
              ),
            ),
            _tile(
              '传感器批处理延迟',
              batchMs == 0 ? '实时（0 ms）' : '${_fmt(batchMs)} ms',
              () => _editNumber(
                index: GravitySensorConfig.batchLatencyUs,
                title: '传感器攒批上报',
                current: batchMs,
                min: 0,
                max: 2000,
                divisions: 40,
                suffix: ' ms',
                hint:
                    '让传感器攒一批数据再上报，调大允许传感器中枢攒包唤醒以省电，转屏反应也越慢。建议 0–2000 ms（默认 0）。',
                toRaw: (v) => (v * 1000.0).round(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}