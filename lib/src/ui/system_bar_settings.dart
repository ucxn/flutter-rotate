import 'dart:io' show Platform;

import 'package:brother_orientation/src/orientation_policy.dart';
import 'package:brother_orientation/src/orientation_storage.dart';
import 'package:brother_orientation/src/ui/ios_orientation_settings.dart';
import 'package:flutter/material.dart';

class SystemBarSettingsPage extends StatefulWidget {
  const SystemBarSettingsPage({super.key});

  @override
  State<SystemBarSettingsPage> createState() => _SystemBarSettingsPageState();
}

class _SystemBarSettingsPageState extends State<SystemBarSettingsPage> {
  static const _androidBehaviors = <(int, String)>[
    (0, '跟随底部胶囊开关'),
    (1, '常规隐藏（边缘一划拉出后常驻显示）'),
    (2, '粘性沉浸（划出半透明，约两秒自动缩回）'),
    (3, '影院模式（轻触屏幕任意位置全部唤出）'),
    (4, '全屏贴边绘制（不隐藏系统栏，画面延伸到底下）'),
    (5, '手动静态指定（仅按显隐开关，不附带沉浸缩回）'),
  ];

  static const _androidCutouts = <(int, String)>[
    (0, '系统默认'),
    (1, '短边铺满（横竖屏均延伸进短边挖孔区）'),
    (2, '永不侵入（横竖屏均严格避开挖孔与刘海）'),
    (3, '四边强行铺满（连长边挖孔也铺满，Android 11 起）'),
  ];

  Future<void> _putAndApply(String key, Object value) async {
    await BrotherOrientationConfig.storage.put(key, value);
    await OrientationPolicy.compile();
    if (mounted) setState(() {});
  }

  String _labelOf(List<(int, String)> options, int value) {
    for (final item in options) {
      if (item.$1 == value) return item.$2;
    }
    return options.first.$2;
  }

  Future<void> _pickInt({
    required String title,
    required String key,
    required int current,
    required List<(int, String)> options,
  }) async {
    final res = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: [
          for (final (value, label) in options)
            ListTile(
              title: Text(label),
              trailing: value == current ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(context).pop(value),
            ),
        ],
      ),
    );
    if (res != null) await _putAndApply(key, res);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('系统栏高级设置')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewPaddingOf(context).bottom + 64,
          ),
          children: [
            SwitchListTile(
              title: const Text('隐藏顶部状态栏'),
              value: OrientationPref.hideStatusBar,
              onChanged: (v) => _putAndApply(OrientationKeys.hideStatusBar, v),
            ),
            if (Platform.isAndroid) ...[
              SwitchListTile(
                title: const Text('隐藏窗口标题栏'),
                subtitle: const Text('平板或自由多窗模式下窗口顶部的标题条（Android 11 起）'),
                value: OrientationPref.androidHideCaptionBar,
                onChanged: (v) =>
                    _putAndApply(OrientationKeys.androidHideCaptionBar, v),
              ),
              ListTile(
                title: const Text('隐藏后的唤出方式'),
                subtitle: Text(
                  _labelOf(
                    _androidBehaviors,
                    OrientationPref.androidSystemBarsBehavior,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _pickInt(
                  title: '隐藏后的唤出方式',
                  key: OrientationKeys.androidSystemBarsBehavior,
                  current: OrientationPref.androidSystemBarsBehavior,
                  options: _androidBehaviors,
                ),
              ),
              ListTile(
                title: const Text('挖孔与刘海区延伸策略'),
                subtitle: Text(
                  _labelOf(_androidCutouts, OrientationPref.androidCutoutMode),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _pickInt(
                  title: '挖孔与刘海区延伸策略',
                  key: OrientationKeys.androidCutoutMode,
                  current: OrientationPref.androidCutoutMode,
                  options: _androidCutouts,
                ),
              ),
              SwitchListTile(
                title: const Text('状态栏对比度系统垫底'),
                subtitle: const Text('关闭后移除系统为保证可读性强制加上的半透明垫底（Android 10 起）'),
                value: OrientationPref.androidStatusBarContrast,
                onChanged: (v) =>
                    _putAndApply(OrientationKeys.androidStatusBarContrast, v),
              ),
              SwitchListTile(
                title: const Text('导航栏对比度系统垫底'),
                subtitle: const Text('关闭后移除底部小白条下方强制加上的灰白垫底（Android 10 起）'),
                value: OrientationPref.androidNavBarContrast,
                onChanged: (v) =>
                    _putAndApply(OrientationKeys.androidNavBarContrast, v),
              ),
            ] else if (Platform.isIOS)
              ...buildIosSystemBarItems(
                context: context,
                onSave: _putAndApply,
                pickInt: _pickInt,
                labelOf: _labelOf,
              ),
          ],
        ),
      ),
    );
  }
}