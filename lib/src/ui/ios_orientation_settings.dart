import 'package:brother_orientation/src/ios_orientation.dart';
import 'package:brother_orientation/src/orientation_mode.dart';
import 'package:flutter/material.dart';

Widget buildIosBrotherRuntimeTile({
  required BuildContext context,
  required BrotherOrientationPhase phase,
  required Future<void> Function(String key, Object value) onSave,
}) {
  final iosMode = IosOrientationPref.brotherRuntimeMode(phase);
  final accent = Color(iosMode.colorValue);
  return ListTile(
    title: const Text('运行期间的旋转方式'),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          iosMode.desc,
          style: TextStyle(color: accent, fontWeight: FontWeight.w500),
        ),
        Text(
          iosMode.androidHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
    trailing: Icon(Icons.chevron_right, color: accent),
    onTap: () async {
      final res = await showDialog<IosBrotherRuntimeMode>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('运行期间的旋转方式'),
          children: [
            for (final item in IosBrotherRuntimeMode.values)
              ListTile(
                leading: Container(
                  width: 12,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Color(item.colorValue),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                title: Text(
                  item.desc,
                  style: TextStyle(
                    color: Color(item.colorValue),
                    fontWeight: item == iosMode ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  item.androidHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                trailing: item == iosMode
                    ? Icon(Icons.check, color: Color(item.colorValue))
                    : null,
                onTap: () => Navigator.of(context).pop(item),
              ),
          ],
        ),
      );
      if (res != null) {
        await onSave(IosOrientationPref.brotherRuntimeKey(phase), res.index);
      }
    },
  );
}

List<Widget> buildIosSystemBarItems({
  required BuildContext context,
  required Future<void> Function(String key, Object value) onSave,
  required Future<void> Function({
    required String title,
    required String key,
    required int current,
    required List<(int, String)> options,
  }) pickInt,
  required String Function(List<(int, String)> options, int value) labelOf,
}) {
  const anims = <(int, String)>[
    (0, '不干预（保留系统默认）'),
    (1, '无动画（瞬切）'),
    (2, '淡入淡出'),
    (3, '上下滑出'),
  ];
  const styles = <(int, String)>[
    (0, '跟随系统深浅色'),
    (1, '强制白色文字'),
    (2, '强制黑色文字'),
  ];
  const homeAutoHide = <(int, String)>[
    (0, '跟随底部胶囊开关'),
    (1, '强制常显（关闭自动淡出）'),
    (2, '强制无操作自动淡出隐身'),
  ];

  String deferEdgesLabel(int mask) {
    if (mask < 0) return '跟随底部胶囊开关';
    if (mask == 0) return '全部关闭';
    return [
      if (mask & 1 != 0) '顶边',
      if (mask & 2 != 0) '左边',
      if (mask & 4 != 0) '底边',
      if (mask & 8 != 0) '右边',
    ].join('、');
  }

  Future<void> editDeferEdges() async {
    final initial = IosOrientationPref.deferSystemGesturesMask;
    var followCapsule = initial < 0;
    var mask = initial < 0 ? 0 : initial;
    final res = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Widget edgeItem(String title, int bit) => CheckboxListTile(
            title: Text(title),
            value: mask & bit != 0,
            enabled: !followCapsule,
            onChanged: (v) => setDialogState(() {
              mask = v == true ? mask | bit : mask & ~bit;
            }),
          );
          return AlertDialog(
            title: const Text('屏幕四边系统手势防误触'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: const Text('跟随底部胶囊开关'),
                    value: followCapsule,
                    onChanged: (v) => setDialogState(() => followCapsule = v),
                  ),
                  const Divider(),
                  edgeItem('顶边（控制中心 / 通知中心二次下滑）', 1),
                  edgeItem('左边（边缘手势二次确认）', 2),
                  edgeItem('底边（小白条二次上滑回桌面）', 4),
                  edgeItem('右边（边缘手势二次确认）', 8),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pop(followCapsule ? -1 : mask),
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
    if (res != null) {
      await onSave(IosOrientationKeys.deferSystemGesturesMask, res);
    }
  }

  return [
    ListTile(
      title: const Text('顶部状态栏切换动画'),
      subtitle: Text(labelOf(anims, IosOrientationPref.statusBarAnim)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => pickInt(
        title: '顶部状态栏切换动画',
        key: IosOrientationKeys.statusBarAnim,
        current: IosOrientationPref.statusBarAnim,
        options: anims,
      ),
    ),
    ListTile(
      title: const Text('顶部状态栏文字颜色'),
      subtitle: Text(labelOf(styles, IosOrientationPref.statusBarStyle)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => pickInt(
        title: '顶部状态栏文字颜色',
        key: IosOrientationKeys.statusBarStyle,
        current: IosOrientationPref.statusBarStyle,
        options: styles,
      ),
    ),
    ListTile(
      title: const Text('底部横条自动淡出'),
      subtitle: Text(
        labelOf(homeAutoHide, IosOrientationPref.homeIndicatorAutoHide),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => pickInt(
        title: '底部横条自动淡出',
        key: IosOrientationKeys.homeIndicatorAutoHide,
        current: IosOrientationPref.homeIndicatorAutoHide,
        options: homeAutoHide,
      ),
    ),
    ListTile(
      title: const Text('屏幕四边系统手势防误触'),
      subtitle: Text(deferEdgesLabel(IosOrientationPref.deferSystemGesturesMask)),
      trailing: const Icon(Icons.chevron_right),
      onTap: editDeferEdges,
    ),
  ];
}