// ignore_for_file: deprecated_member_use
import 'package:bro_rotate/src/orientation_mode.dart';
import 'package:flutter/material.dart';

/// 返回 BrotherRuntimeMode.index；-1 表示沿用「运行期间的旋转方式」；null 为取消。
Future<int?> showRuntimeModePicker(
  BuildContext context, {
  required String title,
  required int value,
  required String Function(BrotherRuntimeMode mode) label,
  bool allowInherit = false,
}) => showDialog<int>(
  context: context,
  builder: (_) => Dialog.fullscreen(
    child: _RuntimeModePicker(title, value, label, allowInherit),
  ),
);

// (格子里的短名, 浅色模式, 深色模式)。色相表示能转到哪，浓淡表示听谁的。
const _looks = <BrotherRuntimeMode, (String, Color, Color)>{
  .inheritRequest: ('沿用当前', Color(0xFF6B7280), Color(0xFFA1A1AA)),
  .unspecified: ('系统默认', Color(0xFF475569), Color(0xFFCBD5E1)),
  .behind: ('跟随下层', Color(0xFF78716C), Color(0xFFBFB5AD)),
  .noSensor: ('自然方向', Color(0xFF334155), Color(0xFF94A3B8)),
  .locked: ('锁定当前', Color(0xFF111111), Color(0xFFFFFFFF)),
  .userLandscape: ('左右可翻', Color(0xFF8B6A4F), Color(0xFFD6B89C)),
  .sensorLandscape: ('左右自翻', Color(0xFFD9480F), Color(0xFFFB923C)),
  .landscape: ('朝左', Color(0xFF9A3412), Color(0xFFFDBA74)),
  .reverseLandscape: ('朝右', Color(0xFF991B1B), Color(0xFFFCA5A5)),
  .userPortrait: ('正倒可翻', Color(0xFF52709E), Color(0xFFA9BCD8)),
  .sensorPortrait: ('正倒自翻', Color(0xFF2563EB), Color(0xFF60A5FA)),
  .portrait: ('正向', Color(0xFF1E3A8A), Color(0xFF93C5FD)),
  .reversePortrait: ('反向', Color(0xFF115E59), Color(0xFF5EEAD4)),
  .user: ('跟随', Color(0xFF5F7A3A), Color(0xFFB5C99A)),
  .sensor: ('传感器', Color(0xFF15803D), Color(0xFF4ADE80)),
  .fullUser: ('跟随', Color(0xFF7E5A9B), Color(0xFFC9B3DB)),
  .fullSensor: ('传感器', Color(0xFF9333EA), Color(0xFFC084FC)),
  .followSystemAllowed: ('看锁·限许可', Color(0xFF9D5C7A), Color(0xFFDDAFC2)), // 这里故意用的术语看锁，上面的听锁不知道会有一天会不会改，但是反正这里并非未统一的bug；2026年了，已经不会出现疏忽导致的问题了，所以所有不统一必然是有意所为。
  .alwaysAutoAllowed: ('无视锁·限许可', Color(0xFFDB2777), Color(0xFFF472B6)),
  .systemGate: ('只读开关', Color(0xFF581C87), Color(0xFFE9D5FF)),
  .appGravity: ('APP 重力', Color(0xFFA16207), Color(0xFFFACC15)),
  .proposedSystem: ('系统推送', Color(0xFF4F46E5), Color(0xFFA5B4FC)),
};

/// 返回 [mode] 在当前明暗主题下的标识色，与选择器内按钮及底栏一致。
Color runtimeModeColor(BrotherRuntimeMode mode, Brightness brightness) {
  final (_, light, dark) = _looks[mode]!;
  return brightness == Brightness.dark ? dark : light;
}

class _RuntimeModePicker extends StatefulWidget {
  const _RuntimeModePicker(
    this.title,
    this.value,
    this.label,
    this.allowInherit,
  );

  final String title;
  final int value;
  final String Function(BrotherRuntimeMode mode) label;
  final bool allowInherit;

  @override
  State<_RuntimeModePicker> createState() => _RuntimeModePickerState();
}

class _RuntimeModePickerState extends State<_RuntimeModePicker> {
  static const _inheritText = '沿用「运行期间的旋转方式」';

  late int _value = widget.value;

  Color _colorOf(BrotherRuntimeMode mode) =>
      runtimeModeColor(mode, Theme.of(context).brightness);

  Widget _button(int value, String text, Color color) {
    final selected = value == _value;
    return OutlinedButton(
      onPressed: () => setState(() => _value = value),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        backgroundColor: selected ? color.withValues(alpha: 0.12) : null,
        side: BorderSide(
          color: selected
              ? color
              : Theme.of(context).colorScheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        minimumSize: const Size(double.infinity, 48),
      ),
      child: Text(text, textAlign: TextAlign.center),
    );
  }

  Widget _mode(BrotherRuntimeMode mode) =>
      _button(mode.index, _looks[mode]!.$1, _colorOf(mode));

  Widget _cell(List<BrotherRuntimeMode> modes) => Padding(
    padding: const EdgeInsets.all(3),
    child: Column(spacing: 4, children: modes.map(_mode).toList()),
  );

  Widget _head(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
  );

  TableRow _row(
    String name,
    BrotherRuntimeMode user,
    BrotherRuntimeMode sensor, [
    List<BrotherRuntimeMode> fixed = const [],
  ]) => TableRow(
    children: [
      _head(name),
      _cell([user]),
      _cell([sensor]),
      fixed.isEmpty ? _head('—') : _cell(fixed),
    ],
  );

  List<Widget> _section(String name, List<BrotherRuntimeMode> modes) => [
    const Divider(height: 32),
    Padding(
      padding: const EdgeInsets.only(left: 3, bottom: 6),
      child: Align(alignment: Alignment.centerLeft, child: _head(name)),
    ),
    for (var i = 0; i < modes.length; i += 2)
      Row(
        children: [
          Expanded(child: _cell([modes[i]])),
          Expanded(
            child: i + 1 < modes.length
                ? _cell([modes[i + 1]])
                : const SizedBox(),
          ),
        ],
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mode = _value < 0 ? null : BrotherRuntimeMode.values[_value];
    return Scaffold(
      appBar: AppBar(leading: const CloseButton(), title: Text(widget.title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (widget.allowInherit) ...[
                _button(-1, _inheritText, theme.colorScheme.primary),
                const SizedBox(height: 16),
              ],
              Table(
                columnWidths: const {0: FixedColumnWidth(36)},
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    children: [
                      const SizedBox(),
                      _head('听锁'),
                      _head('无视锁'),
                      _head('固定'),
                    ],
                  ),
                  _row('横屏', .userLandscape, .sensorLandscape, const [
                    .landscape,
                    .reverseLandscape,
                  ]),
                  _row('竖屏', .userPortrait, .sensorPortrait, const [
                    .portrait,
                    .reversePortrait,
                  ]),
                  _row('三向', .user, .sensor),
                  _row('四向', .fullUser, .fullSensor),
                ],
              ),
              ..._section('不分方向', const [
                .inheritRequest,
                .unspecified,
                .behind,
                .noSensor,
                .locked,
              ]),
              ..._section('自研组合与接管', const [
                .followSystemAllowed,
                .alwaysAutoAllowed,
                .systemGate,
                .appGravity,
                .proposedSystem,
              ]),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Material(
        color: theme.colorScheme.surfaceContainer,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    mode == null ? _inheritText : widget.label(mode),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: mode == null ? null : _colorOf(mode),
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(_value),
                  child: const Text('确定'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
