import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Лёгкий markdown из ответов Healthly AI (MOBILE_HANDOFF.md: абзацы, списки «- » и «1. », **жирный**).
/// Рендерим сами, как текст: без HTML и без лишней библиотеки.
class SimpleMarkdown extends StatelessWidget {
  const SimpleMarkdown(this.text, {super.key, this.color, this.fontSize = 14.5});

  final String text;
  final Color? color;
  final double fontSize;

  static final _bullet = RegExp(r'^\s*[-*•]\s+(.*)$');
  static final _numbered = RegExp(r'^\s*(\d+)[.)]\s+(.*)$');
  static final _heading = RegExp(r'^\s*#{1,6}\s+(.*)$');
  static final _bold = RegExp(r'\*\*(.+?)\*\*');

  @override
  Widget build(BuildContext context) {
    final base = GoogleFonts.inter(fontSize: fontSize, height: 1.5, color: color);
    final blocks = <Widget>[];
    var previousEmpty = true;

    for (final raw in text.replaceAll('\r\n', '\n').split('\n')) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        if (!previousEmpty) blocks.add(const SizedBox(height: 8));
        previousEmpty = true;
        continue;
      }
      previousEmpty = false;

      final bullet = _bullet.firstMatch(line);
      final numbered = _numbered.firstMatch(line);
      final heading = _heading.firstMatch(line);
      if (bullet != null) {
        blocks.add(_listItem('•', bullet.group(1)!, base));
      } else if (numbered != null) {
        blocks.add(_listItem('${numbered.group(1)}.', numbered.group(2)!, base));
      } else if (heading != null) {
        blocks.add(Text.rich(_spans(heading.group(1)!, base.copyWith(fontWeight: FontWeight.w600))));
      } else {
        blocks.add(Text.rich(_spans(line, base)));
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: blocks);
  }

  Widget _listItem(String marker, String content, TextStyle style) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 20, child: Text(marker, style: style)),
            Expanded(child: Text.rich(_spans(content, style))),
          ],
        ),
      );

  /// **жирный** → TextSpan с w600, остальное как есть.
  static TextSpan _spans(String text, TextStyle style) {
    final children = <TextSpan>[];
    var last = 0;
    for (final m in _bold.allMatches(text)) {
      if (m.start > last) children.add(TextSpan(text: text.substring(last, m.start)));
      children.add(TextSpan(text: m.group(1), style: const TextStyle(fontWeight: FontWeight.w600)));
      last = m.end;
    }
    if (last < text.length) children.add(TextSpan(text: text.substring(last)));
    return TextSpan(style: style, children: children);
  }
}
