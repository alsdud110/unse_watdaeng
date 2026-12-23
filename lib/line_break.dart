import 'package:flutter/material.dart';

/// 한글 줄바꿈: Flutter 는 "좋아/요" 처럼 단어 중간에서도 줄을 바꾼다.
/// 글자 사이에 Word Joiner(U+2060)를 넣어 띄어쓰기에서만 바뀌게 한다(CSS keep-all 과 같음).
extension KeepAll on String {
  String get keepAll {
    final chars = characters.toList();
    final out = StringBuffer();
    for (var i = 0; i < chars.length; i++) {
      out.write(chars[i]);
      if (i + 1 < chars.length &&
          chars[i].trim().isNotEmpty &&
          chars[i + 1].trim().isNotEmpty) {
        out.write('\u2060');
      }
    }
    return out.toString();
  }
}

/// 두 줄 이상 될 수 있는 문장은 Text 대신 이것을 쓴다.
class FlowText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  const FlowText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) => Text(
    text.keepAll,
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
    semanticsLabel: text,
  );
}

/// 한 줄이어야 하는 짧은 제목·라벨. 폭이 모자라면 줄을 바꾸지 않고 글자를 줄인다.
class FitLine extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const FitLine(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(text, style: style, maxLines: 1, softWrap: false),
  );
}
