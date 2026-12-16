import 'package:brother_orientation/src/orientation_platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

class IosRotationLabPage extends StatefulWidget {
  const IosRotationLabPage({super.key});

  @override
  State<IosRotationLabPage> createState() => _IosRotationLabPageState();
}

class _IosRotationLabPageState extends State<IosRotationLabPage> {
  // 目标界面方向：1=正竖, 3=左横(听筒在左), 4=右横(听筒在右), 2=倒竖
  int _targetOri = 3;
  String _info = '正在读取设备状态...';
  String _log = '点下面任意按钮开始暴力实测（哪怕当场闪退也是有效情报）';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refreshInfo();
  }

  Future<void> _refreshInfo() async {
    final text = await OrientationPlatform.iosLab('info');
    if (mounted) setState(() => _info = text);
  }

  Future<void> _run(String action, [int? arg]) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final out = await OrientationPlatform.iosLab(action, arg ?? _targetOri);
      final info = await OrientationPlatform.iosLab('info');
      if (mounted) {
        setState(() {
          _log = out;
          _info = info;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _log = 'Dart 通道异常: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyAll() async {
    await Clipboard.setData(
      ClipboardData(text: '=== 环境状态 ===\n$_info\n\n=== 实验输出 ===\n$_log'),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已复制全部状态和日志到剪贴板')),
    );
  }

  Widget _btn(String label, String action, {int? arg, Color? color}) =>
      FilledButton.tonal(
        style: color == null
            ? null
            : FilledButton.styleFrom(
                backgroundColor: color.withValues(alpha: 0.18),
                foregroundColor: color,
              ),
        onPressed: _busy ? null : () => _run(action, arg),
        child: Text(label),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('iPad 旋转野路子试验台（临时）'),
        actions: [
          IconButton(
            tooltip: '刷新状态',
            onPressed: _busy ? null : _refreshInfo,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: '复制全部日志',
            onPressed: _copyAll,
            icon: const Icon(Icons.copy),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _busy ? null : () => _run('resetAll', 0),
                  child: const Text('全部归零复原 (0°)'),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : _copyAll,
                  child: const Text('一键复制日志'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              '目标方向（作用于野路子 1 全套实验）',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final item in const [
                  (1, '正竖屏'),
                  (3, '左横屏（听筒在左）'),
                  (4, '右横屏（听筒在右）'),
                  (2, '倒竖屏'),
                ])
                  ChoiceChip(
                    label: Text(item.$2),
                    selected: _targetOri == item.$1,
                    onSelected: (_) => setState(() => _targetOri = item.$1),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              '野路子 1：直捅私有接口与绕过全屏检查（单个按钮独立测，崩了就知道是谁）',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _btn('0. 对照组：正规请求（吐完整报错）', 'official'),
                _btn('1A. 进程内撒谎全屏 + 场景请求', 'officialSpoof', color: Colors.deepOrange),
                _btn('1B-1. 主窗口私有旋转(4参)', 'winSetRotatable', color: Colors.purple),
                _btn('1B-2. 主窗口私有旋转(跳回调)', 'winRotateWindow', color: Colors.purple),
                _btn('1B-3. 主窗口私有旋转(3参)', 'winSetRotatable3', color: Colors.purple),
                _btn('1B-4. 主窗口强制更新方向', 'winUpdateToOri', color: Colors.purple),
                _btn('1C. 直捅底层场景客户端设置', 'sceneClientSettings', color: Colors.indigo),
                _btn('1D. 老派设备方向键值注入', 'deviceKvc', color: Colors.teal),
                _btn('1E. 弹出原生独占全屏模态页', 'modalFullScreen', color: Colors.blue),
                _btn('情报：扫描真机私有方法表', 'scanSelectors', color: Colors.brown),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              '野路子 2A：原生最底层旋转引擎根视图（转完直接退回主页去点视频、弹菜单实测）',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _btn('根视图 0°', 'nativeView', arg: 0),
                _btn('根视图 顺时针 90°', 'nativeView', arg: 1, color: Colors.green.shade700),
                _btn('根视图 180°', 'nativeView', arg: 2, color: Colors.green.shade700),
                _btn('根视图 逆时针 90°', 'nativeView', arg: 3, color: Colors.green.shade700),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              '野路子 2B：原生最底层直接旋转整个主窗口（和 2A 对比手势与播放器表现）',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _btn('主窗口 0°', 'nativeWindow', arg: 0),
                _btn('主窗口 顺时针 90°', 'nativeWindow', arg: 1, color: Colors.blue.shade700),
                _btn('主窗口 180°', 'nativeWindow', arg: 2, color: Colors.blue.shade700),
                _btn('主窗口 逆时针 90°', 'nativeWindow', arg: 3, color: Colors.blue.shade700),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                '=== 最近一次实验输出 ===\n$_log',
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: SelectableText(
                '=== 当前设备与底层环境 ===\n$_info',
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}