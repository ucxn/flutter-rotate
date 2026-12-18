import 'dart:async' show Timer;

import 'package:brother_orientation/src/orientation_platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

class IosSensorLabPage extends StatefulWidget {
  const IosSensorLabPage({super.key});

  @override
  State<IosSensorLabPage> createState() => _IosSensorLabPageState();
}

class _IosSensorLabPageState extends State<IosSensorLabPage> {
  String _snapshot = '正在点火全部传感器与私房探针...';
  String _methods = '';
  int _bksMode = 0;
  Timer? _timer;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    _initLab();
  }

  Future<void> _initLab() async {
    try {
      final text = await OrientationPlatform.iosSensorLab('start');
      if (mounted) setState(() => _snapshot = text);
    } catch (e) {
      if (mounted) setState(() => _snapshot = '启动失败: $e');
    }
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _refresh();
    });
  }

  Future<void> _refresh() async {
    if (_polling || !mounted) return;
    _polling = true;
    try {
      final text = await OrientationPlatform.iosSensorLab('snapshot');
      if (mounted) setState(() => _snapshot = text);
    } catch (_) {
    } finally {
      _polling = false;
    }
  }

  Future<void> _run(String action, [int arg = 0]) async {
    try {
      final text = await OrientationPlatform.iosSensorLab(action, arg);
      if (!mounted) return;
      if (action == 'dumpMethods') {
        setState(() => _methods = text);
      } else {
        setState(() => _snapshot = text);
      }
    } catch (e) {
      if (mounted) setState(() => _snapshot = '通道异常: $e');
    }
  }

  Future<void> _copyAll() async {
    final buf = StringBuffer('=== 实时对轰战报 ===\n$_snapshot');
    if (_methods.isNotEmpty) {
      buf
        ..writeln('\n\n=== 运行时方法表 ===')
        ..write(_methods);
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已复制全部战报到剪贴板')),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    OrientationPlatform.iosSensorLab('stop');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('苹果物理姿态野路子试验台'),
        actions: [
          IconButton(
            tooltip: '复制全部战报',
            icon: const Icon(Icons.copy_all),
            onPressed: _copyAll,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 40),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('私房主动模式'),
                selected: _bksMode == 0,
                onSelected: (_) {
                  setState(() => _bksMode = 0);
                  _run('bksMode', 0);
                },
              ),
              ChoiceChip(
                label: const Text('私房被动模式'),
                selected: _bksMode == 1,
                onSelected: (_) {
                  setState(() => _bksMode = 1);
                  _run('bksMode', 1);
                },
              ),
              ChoiceChip(
                label: const Text('私房+原加速'),
                selected: _bksMode == 2,
                onSelected: (_) {
                  setState(() => _bksMode = 2);
                  _run('bksMode', 2);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: () => _run('lockPortrait'),
                child: const Text('锁死正竖屏'),
              ),
              FilledButton.tonal(
                onPressed: () => _run('unlockAll'),
                child: const Text('放开四向'),
              ),
              OutlinedButton(
                onPressed: () => _run('clearLog'),
                child: const Text('清流水'),
              ),
              OutlinedButton(
                onPressed: () => _run('dumpMethods'),
                child: const Text('扒运行时方法表'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: SelectableText(
              _snapshot,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
          if (_methods.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.secondaryContainer.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                _methods,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ],
        ],
      ),
    );
  }
}