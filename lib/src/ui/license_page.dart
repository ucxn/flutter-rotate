// ignore_for_file: deprecated_member_use
import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, rootBundle;

const _kLicenseAsset = 'packages/bro_rotate/LICENSE.md';
final _kTexBold = RegExp(r'\\textbf\{([^}]+)\}');
final _kBrTag = RegExp(r'<br\s*/?>', caseSensitive: false);
final _kTableSep = RegExp(r'^\|[\s:|\-]+\|$');
final _kOrdered = RegExp(r'^(\d+)\.\s+(.*)$');

class BrotherLicensePage extends StatefulWidget {
  const BrotherLicensePage({super.key});

  @override
  State<BrotherLicensePage> createState() => _BrotherLicensePageState();
}

class _BrotherLicensePageState extends State<BrotherLicensePage> {
  String? _raw;
  List<_MdBlock>? _blocks;
  bool _showRaw = false;
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void initState() {
    super.initState();
    rootBundle.loadString(_kLicenseAsset).then((text) {
      if (!mounted) return;
      setState(() {
        _raw = text;
        _blocks = _parseBlocks(text);
      });
    });
  }

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  Future<void> _copyText(String text, String tip) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(tip)));
  }

  TextSpan _buildInline(
    String input,
    TextStyle base,
    ColorScheme cs, {
    bool centered = false,
  }) {
    final spans = <InlineSpan>[];
    final len = input.length;
    var i = 0;
    final buf = StringBuffer();

    void flush() {
      if (buf.isNotEmpty) {
        spans.add(TextSpan(text: buf.toString()));
        buf.clear();
      }
    }

    while (i < len) {
      // $\Large{\textbf{...}}$
      if (input.codeUnitAt(i) == 0x24) {
        final end = input.indexOf(r'$', i + 1);
        if (end > i + 1) {
          final m = _kTexBold.firstMatch(input.substring(i + 1, end));
          if (m != null) {
            flush();
            spans.add(
              TextSpan(
                text: m.group(1),
                style: base.copyWith(
                  fontSize: (base.fontSize ?? 14) + (centered ? 4 : 2),
                  fontWeight: FontWeight.w800,
                  color: cs.primary,
                ),
              ),
            );
            i = end + 1;
            continue;
          }
        }
      }

      // **bold**
      if (i + 1 < len &&
          input.codeUnitAt(i) == 0x2A &&
          input.codeUnitAt(i + 1) == 0x2A) {
        final end = input.indexOf('**', i + 2);
        if (end > i + 2) {
          flush();
          spans.add(
            _buildInline(
              input.substring(i + 2, end),
              base.copyWith(fontWeight: FontWeight.w700),
              cs,
              centered: centered,
            ),
          );
          i = end + 2;
          continue;
        }
      }

      // `code`
      if (input.codeUnitAt(i) == 0x60) {
        final end = input.indexOf('`', i + 1);
        if (end > i + 1) {
          flush();
          spans.add(
            TextSpan(
              text: ' ${input.substring(i + 1, end)} ',
              style: base.copyWith(
                fontFamily: 'monospace',
                fontSize: (base.fontSize ?? 14) - 1,
                backgroundColor: cs.surfaceContainerHighest,
                color: cs.onSurface,
              ),
            ),
          );
          i = end + 1;
          continue;
        }
      }

      // [label](url)
      if (input.codeUnitAt(i) == 0x5B) {
        final closeBracket = input.indexOf('](', i + 1);
        if (closeBracket > i + 1) {
          final closeParen = input.indexOf(')', closeBracket + 2);
          if (closeParen > closeBracket + 2) {
            final url = input.substring(closeBracket + 2, closeParen);
            flush();
            final rec = TapGestureRecognizer()
              ..onTap = () => _copyText(url, '已复制链接：$url');
            _recognizers.add(rec);
            spans.add(
              TextSpan(
                text: input.substring(i + 1, closeBracket),
                recognizer: rec,
                style: base.copyWith(
                  color: cs.primary,
                  decoration: TextDecoration.underline,
                  decorationColor: cs.primary.withValues(alpha: 0.5),
                ),
              ),
            );
            i = closeParen + 1;
            continue;
          }
        }
      }

      // *italic* (avoid breaking paths or regexes)
      if (input.codeUnitAt(i) == 0x2A &&
          (i == 0 || input.codeUnitAt(i - 1) != 0x2A)) {
        final end = input.indexOf('*', i + 1);
        if (end > i + 1 && !input.substring(i + 1, end).contains('\n')) {
          flush();
          spans.add(
            _buildInline(
              input.substring(i + 1, end),
              base.copyWith(
                fontStyle: FontStyle.italic,
                color: cs.onSurfaceVariant,
              ),
              cs,
              centered: centered,
            ),
          );
          i = end + 1;
          continue;
        }
      }

      // bare https://...
      if (input.startsWith('https://', i)) {
        var end = i + 8;
        while (end < len) {
          final ch = input.codeUnitAt(end);
          if (ch <= 0x20 || ch == 0x3C || ch == 0x29 || ch > 0x7E) break;
          end++;
        }
        final url = input.substring(i, end);
        flush();
        final rec = TapGestureRecognizer()
          ..onTap = () => _copyText(url, '已复制链接：$url');
        _recognizers.add(rec);
        spans.add(
          TextSpan(
            text: url,
            recognizer: rec,
            style: base.copyWith(
              color: cs.primary,
              decoration: TextDecoration.underline,
              decorationColor: cs.primary.withValues(alpha: 0.5),
            ),
          ),
        );
        i = end;
        continue;
      }

      buf.writeCharCode(input.codeUnitAt(i));
      i++;
    }

    flush();
    return TextSpan(style: base, children: spans);
  }

  Widget _renderBlock(_MdBlock block, ThemeData theme) {
    final cs = theme.colorScheme;
    final bodyStyle =
        (theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14)).copyWith(
          height: 1.65,
          color: cs.onSurface,
        );

    switch (block) {
      case _MdDivider():
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1, thickness: 0.8, color: cs.outlineVariant),
        );

      case _MdHeading(:final level, :final text):
        if (level == 1) {
          return Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Text.rich(
              _buildInline(
                text,
                (theme.textTheme.titleLarge ?? const TextStyle(fontSize: 20))
                    .copyWith(fontWeight: FontWeight.w800, height: 1.35),
                cs,
              ),
            ),
          );
        }
        if (level == 2) {
          return Padding(
            padding: const EdgeInsets.only(top: 22, bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 3.5,
                  height: 18,
                  margin: const EdgeInsets.only(right: 9),
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    _buildInline(
                      text,
                      (theme.textTheme.titleMedium ??
                              const TextStyle(fontSize: 16.5))
                          .copyWith(fontWeight: FontWeight.w700, height: 1.35),
                      cs,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text.rich(
            _buildInline(
              text,
              (theme.textTheme.titleSmall ?? const TextStyle(fontSize: 14.5))
                  .copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                    height: 1.4,
                  ),
              cs,
            ),
          ),
        );

      case _MdHero(:final lines):
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 12),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
          ),
          child: Column(
            children: [
              for (var idx = 0; idx < lines.length; idx++)
                Padding(
                  padding: EdgeInsets.only(top: idx == 0 ? 0 : 6),
                  child: Text.rich(
                    _buildInline(
                      lines[idx].text,
                      bodyStyle.copyWith(
                        fontSize: switch (lines[idx].level) {
                          1 => 20,
                          3 => 15,
                          _ => 13,
                        },
                        fontWeight: lines[idx].level > 0
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: lines[idx].level == 1
                            ? cs.primary
                            : cs.onSurface,
                      ),
                      cs,
                      centered: true,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        );

      case _MdQuote(:final text):
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.fromLTRB(13, 10, 14, 10),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHigh.withValues(alpha: 0.7),
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(10),
              bottomRight: Radius.circular(10),
              topLeft: Radius.circular(3),
              bottomLeft: Radius.circular(3),
            ),
            border: Border(left: BorderSide(color: cs.primary, width: 3)),
          ),
          child: Text.rich(_buildInline(text, bodyStyle, cs)),
        );

      case _MdListItem(:final marker, :final text):
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (marker != null)
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  margin: const EdgeInsets.only(top: 2, right: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    marker,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                )
              else
                Container(
                  width: 5.5,
                  height: 5.5,
                  margin: const EdgeInsets.only(top: 9, left: 4, right: 11),
                  decoration: BoxDecoration(
                    color: cs.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              Expanded(child: Text.rich(_buildInline(text, bodyStyle, cs))),
            ],
          ),
        );

      case _MdTable(:final headers, :final aligns, :final rows):
        final colCount = headers.length;
        final colWidths = colCount == 3
            ? const <int, TableColumnWidth>{
                0: FlexColumnWidth(2.2),
                1: IntrinsicColumnWidth(),
                2: FlexColumnWidth(2.6),
              }
            : null;
        final cellStyle = bodyStyle.copyWith(fontSize: 12.8, height: 1.5);
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: cs.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: Table(
            columnWidths: colWidths,
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            border: TableBorder.symmetric(
              inside: BorderSide(
                color: cs.outlineVariant.withValues(alpha: 0.55),
                width: 0.6,
              ),
            ),
            children: [
              TableRow(
                decoration: BoxDecoration(color: cs.surfaceContainerHighest),
                children: [
                  for (var c = 0; c < colCount; c++)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      child: Text.rich(
                        _buildInline(
                          headers[c],
                          cellStyle.copyWith(fontWeight: FontWeight.w700),
                          cs,
                        ),
                        textAlign: c < aligns.length
                            ? aligns[c]
                            : TextAlign.left,
                      ),
                    ),
                ],
              ),
              for (var r = 0; r < rows.length; r++)
                TableRow(
                  decoration: BoxDecoration(
                    color: r.isOdd
                        ? cs.surfaceContainerLow.withValues(alpha: 0.65)
                        : null,
                  ),
                  children: [
                    for (var c = 0; c < colCount; c++)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Text.rich(
                          _buildInline(
                            c < rows[r].length ? rows[r][c] : '',
                            cellStyle,
                            cs,
                          ),
                          textAlign: c < aligns.length
                              ? aligns[c]
                              : TextAlign.left,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );

      case _MdParagraph(:final text):
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text.rich(_buildInline(text, bodyStyle, cs)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    final theme = Theme.of(context);
    final raw = _raw;
    final blocks = _blocks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('哥哥软件许可证'),
        actions: [
          IconButton(
            tooltip: _showRaw ? '排版视图' : '查看原文',
            onPressed: raw == null
                ? null
                : () => setState(() => _showRaw = !_showRaw),
            icon: Icon(_showRaw ? Icons.article_outlined : Icons.code_rounded),
          ),
          IconButton(
            tooltip: '复制许可证全文',
            onPressed: raw == null
                ? null
                : () => _copyText(raw, '已复制许可证全文到剪贴板'),
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: raw == null || blocks == null
            ? const Center(child: CircularProgressIndicator())
            : SelectionArea(
                child: _showRaw
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
                        child: Text(
                          raw,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12.5,
                            height: 1.55,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 56),
                        children: [
                          for (final block in blocks)
                            _renderBlock(block, theme),
                        ],
                      ),
              ),
      ),
    );
  }
}

sealed class _MdBlock {
  const _MdBlock();
}

final class _MdDivider extends _MdBlock {
  const _MdDivider();
}

final class _MdHeading extends _MdBlock {
  final int level;
  final String text;
  const _MdHeading(this.level, this.text);
}

final class _HeroLine {
  final int level;
  final String text;
  const _HeroLine(this.level, this.text);
}

final class _MdHero extends _MdBlock {
  final List<_HeroLine> lines;
  const _MdHero(this.lines);
}

final class _MdQuote extends _MdBlock {
  final String text;
  const _MdQuote(this.text);
}

final class _MdListItem extends _MdBlock {
  final String? marker;
  final String text;
  const _MdListItem(this.marker, this.text);
}

final class _MdTable extends _MdBlock {
  final List<String> headers;
  final List<TextAlign> aligns;
  final List<List<String>> rows;
  const _MdTable(this.headers, this.aligns, this.rows);
}

final class _MdParagraph extends _MdBlock {
  final String text;
  const _MdParagraph(this.text);
}

String _cleanBreak(String line) {
  var s = line.replaceAll(_kBrTag, '\n');
  if (s.endsWith(r'\')) {
    s = '${s.substring(0, s.length - 1)}\n';
  }
  return s;
}

List<String> _splitTableRow(String line) {
  var s = line.trim();
  if (s.startsWith('|')) s = s.substring(1);
  if (s.endsWith('|')) s = s.substring(0, s.length - 1);
  return s.split('|').map((c) => c.trim()).toList();
}

List<_MdBlock> _parseBlocks(String raw) {
  final lines = raw.replaceAll('\r\n', '\n').split('\n');
  final blocks = <_MdBlock>[];
  final n = lines.length;
  var i = 0;

  while (i < n) {
    final trimmed = lines[i].trim();
    if (trimmed.isEmpty) {
      i++;
      continue;
    }

    // <div align="center"> ... </div>
    if (trimmed.startsWith('<div')) {
      final heroLines = <_HeroLine>[];
      i++;
      while (i < n && !lines[i].trim().startsWith('</div>')) {
        final t = lines[i].trim();
        if (t.isNotEmpty) {
          if (t.startsWith('### ')) {
            heroLines.add(_HeroLine(3, _cleanBreak(t.substring(4)).trim()));
          } else if (t.startsWith('## ')) {
            heroLines.add(_HeroLine(2, _cleanBreak(t.substring(3)).trim()));
          } else if (t.startsWith('# ')) {
            heroLines.add(_HeroLine(1, _cleanBreak(t.substring(2)).trim()));
          } else {
            heroLines.add(_HeroLine(0, _cleanBreak(t).trim()));
          }
        }
        i++;
      }
      if (i < n) i++; // skip </div>
      if (heroLines.isNotEmpty) blocks.add(_MdHero(heroLines));
      continue;
    }

    // ---
    if (trimmed == '---' || trimmed == '***') {
      blocks.add(const _MdDivider());
      i++;
      continue;
    }

    // headings
    if (trimmed.startsWith('### ')) {
      blocks.add(_MdHeading(3, _cleanBreak(trimmed.substring(4)).trim()));
      i++;
      continue;
    }
    if (trimmed.startsWith('## ')) {
      blocks.add(_MdHeading(2, _cleanBreak(trimmed.substring(3)).trim()));
      i++;
      continue;
    }
    if (trimmed.startsWith('# ')) {
      blocks.add(_MdHeading(1, _cleanBreak(trimmed.substring(2)).trim()));
      i++;
      continue;
    }

    // blockquote
    if (trimmed.startsWith('>')) {
      final buf = StringBuffer();
      while (i < n && lines[i].trim().startsWith('>')) {
        var q = lines[i].trim().substring(1);
        if (q.startsWith(' ')) q = q.substring(1);
        if (buf.isNotEmpty && !buf.toString().endsWith('\n')) {
          buf.write('\n');
        }
        buf.write(_cleanBreak(q).trimRight());
        i++;
      }
      blocks.add(_MdQuote(buf.toString()));
      continue;
    }

    // table
    if (trimmed.startsWith('|') &&
        i + 1 < n &&
        _kTableSep.hasMatch(lines[i + 1].trim())) {
      final headers = _splitTableRow(trimmed);
      final aligns = [
        for (final c in _splitTableRow(lines[i + 1]))
          c.startsWith(':') && c.endsWith(':')
              ? TextAlign.center
              : c.endsWith(':')
              ? TextAlign.right
              : TextAlign.left,
      ];
      i += 2;
      final rows = <List<String>>[];
      while (i < n && lines[i].trim().startsWith('|')) {
        rows.add(_splitTableRow(lines[i]));
        i++;
      }
      blocks.add(_MdTable(headers, aligns, rows));
      continue;
    }

    // ordered list (with indented continuation lines)
    final ordMatch = _kOrdered.firstMatch(trimmed);
    if (ordMatch != null) {
      final marker = ordMatch.group(1)!;
      final buf = StringBuffer(_cleanBreak(ordMatch.group(2)!));
      i++;
      while (i < n) {
        final rawLine = lines[i];
        final t = rawLine.trim();
        if (t.isEmpty) {
          // keep paragraph continuation if next non-empty line is indented
          if (i + 1 < n &&
              lines[i + 1].startsWith('   ') &&
              lines[i + 1].trim().isNotEmpty) {
            if (!buf.toString().endsWith('\n')) buf.write('\n');
            buf.write('\n');
            i++;
            continue;
          }
          break;
        }
        if (rawLine.startsWith('  ')) {
          if (!buf.toString().endsWith('\n')) buf.write('\n');
          buf.write(_cleanBreak(t));
          i++;
          continue;
        }
        break;
      }
      blocks.add(_MdListItem(marker, buf.toString().trimRight()));
      continue;
    }

    // unordered list
    if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
      final buf = StringBuffer(_cleanBreak(trimmed.substring(2)));
      i++;
      while (i < n && lines[i].startsWith('  ') && lines[i].trim().isNotEmpty) {
        if (!buf.toString().endsWith('\n')) buf.write('\n');
        buf.write(_cleanBreak(lines[i].trim()));
        i++;
      }
      blocks.add(_MdListItem(null, buf.toString().trimRight()));
      continue;
    }

    // paragraph
    final buf = StringBuffer();
    while (i < n) {
      final t = lines[i].trim();
      if (t.isEmpty ||
          t.startsWith('#') ||
          t.startsWith('>') ||
          t.startsWith('<div') ||
          t == '---' ||
          t.startsWith('|') ||
          t.startsWith('- ') ||
          _kOrdered.hasMatch(t)) {
        break;
      }
      if (buf.isNotEmpty && !buf.toString().endsWith('\n')) {
        buf.write('\n');
      }
      buf.write(_cleanBreak(t));
      i++;
    }
    blocks.add(_MdParagraph(buf.toString().trimRight()));
  }

  return blocks;
}
