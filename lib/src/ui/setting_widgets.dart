// ignore_for_file: deprecated_member_use
import 'package:bro_rotate/src/orientation_storage.dart';
import 'package:flutter/material.dart';

class BrotherSelectDialog<T> extends StatelessWidget {
  final T? value;
  final String title;
  final List<(T, String)> values;
  final Widget Function(BuildContext, int)? titleBuilder;
  final Widget Function(BuildContext, int)? subtitleBuilder;

  const BrotherSelectDialog({
    super.key,
    this.value,
    required this.values,
    required this.title,
    this.titleBuilder,
    this.subtitleBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final titleMedium = Theme.of(context).textTheme.titleMedium;
    return AlertDialog(
      clipBehavior: Clip.hardEdge,
      title: Text(title),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      content: SingleChildScrollView(
        child: RadioGroup<T>(
          groupValue: value,
          onChanged: (v) => Navigator.of(context).pop(v ?? value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < values.length; i++)
                RadioListTile<T>(
                  dense: true,
                  toggleable: true,
                  value: values[i].$1,
                  title:
                      titleBuilder?.call(context, i) ??
                      Text(values[i].$2, style: titleMedium),
                  subtitle: subtitleBuilder?.call(context, i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget brotherSmallSwitch({
  required bool value,
  required ValueChanged<bool> onChanged,
}) => Align(
  widthFactor: 0.8,
  heightFactor: 0.8,
  child: Transform.scale(
    scale: 0.8,
    child: Switch(
      padding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      value: value,
      onChanged: onChanged,
    ),
  ),
);

class BrotherSwitchItem extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String setKey;
  final bool defaultVal;
  final ValueChanged<bool>? onChanged;
  final bool large;

  const BrotherSwitchItem({
    super.key,
    required this.title,
    this.subtitle,
    required this.setKey,
    this.defaultVal = false,
    this.onChanged,
    this.large = false,
  });

  @override
  State<BrotherSwitchItem> createState() => _BrotherSwitchItemState();
}

class _BrotherSwitchItemState extends State<BrotherSwitchItem> {
  late bool _val;

  @override
  void initState() {
    super.initState();
    _val = BrotherOrientationConfig.storage.get(
      widget.setKey,
      defaultValue: widget.defaultVal,
    ) as bool;
  }

  @override
  void didUpdateWidget(covariant BrotherSwitchItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.setKey != widget.setKey) {
      _val = BrotherOrientationConfig.storage.get(
        widget.setKey,
        defaultValue: widget.defaultVal,
      ) as bool;
    }
  }

  Future<void> _toggle(bool next) async {
    setState(() => _val = next);
    await BrotherOrientationConfig.storage.put(widget.setKey, next);
    widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.large) {
      return SwitchListTile(
        title: Text(widget.title),
        subtitle: widget.subtitle == null ? null : Text(widget.subtitle!),
        value: _val,
        onChanged: _toggle,
      );
    }
    return ListTile(
      title: Text(widget.title),
      subtitle: widget.subtitle == null ? null : Text(widget.subtitle!),
      trailing: brotherSmallSwitch(value: _val, onChanged: _toggle),
      onTap: () => _toggle(!_val),
    );
  }
}