import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_watdaeng/birth_wheel.dart';
import 'package:unse_watdaeng/evening.dart';
import 'package:unse_watdaeng/main.dart';

import 'evening_test.dart' show FakeNotifier;

/// 실제 글꼴로 모든 화면을 그려, 줄이 단어 중간에서 바뀌거나 화면 밖으로 넘치는 곳을 찾는다.
Future<void> _loadFonts() async {
  for (final (family, file) in [
    ('GowunBatang', 'GowunBatang-Bold'),
    ('GowunDodum', 'GowunDodum-Regular'),
    ('HanjaSerif', 'HanjaSerif-Bold'),
  ]) {
    final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
}

String _show(String s) => s.replaceAll('\u2060', '').replaceAll('\u00A0', ' ');

/// 화면에 그려진 글 가운데 단어 중간에서 줄이 바뀐 것
Set<String> _badBreaks(WidgetTester t) {
  final bad = <String>{};
  final wheels = {
    for (final type in [CupertinoDatePicker, LunarDatePicker])
      for (final e in find.byType(type).evaluate()) e.renderObject,
  }; // 날짜 휠은 시스템 글꼴이라 여기서는 폭을 잴 수 없다(기기에서 확인)
  void visit(RenderObject o) {
    if (wheels.contains(o)) return;
    if (o is RenderParagraph && o.hasSize) {
      final text = o.text.toPlainText();
      final p = TextPainter(
        text: o.text,
        textDirection: TextDirection.ltr,
        textScaler: o.textScaler,
        maxLines: o.maxLines,
      )..layout(maxWidth: o.constraints.maxWidth);
      var at = 0;
      while (at < text.length) {
        final end = p.getLineBoundary(TextPosition(offset: at)).end;
        if (end <= at || end >= text.length) break;
        final (a, b) = (text[end - 1], text[end]);
        if (a.trim().isNotEmpty && b.trim().isNotEmpty) {
          bad.add(
            '${_show(text.substring(0, end))}⏎${_show(text.substring(end))}',
          );
        }
        at = text[end] == '\n' ? end + 1 : end;
      }
      p.dispose();
    }
    o.visitChildren(visit);
  }

  visit(t.binding.rootElement!.renderObject!);
  return bad;
}

void main() {
  setUpAll(_loadFonts);
  setUp(() => eveningNotifier = FakeNotifier());

  for (final width in [320.0, 360.0, 411.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('줄바꿈: 폭 ${width.toInt()}, 글자 $scale배', (t) async {
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final problems = <String>[];

        Future<void> check(String screen) async {
          await t.pump();
          await t.pump(const Duration(seconds: 4));
          for (final b in _badBreaks(t)) {
            problems.add('[$screen] $b');
          }
          for (Object? e; (e = t.takeException()) != null;) {
            problems.add('[$screen] ${e.toString().split('\n').first}');
          }
        }

        Future<void> tap(Finder f) async {
          await t.tap(f.first);
          await t.pump();
          await t.pump(const Duration(seconds: 2));
        }

        // 강아지 고르기·정보 입력은 실제 폰 높이로
        t.view.physicalSize = Size(width, width == 360 ? 640 : 740); // 360×640 은 세로로 짧은 폰
        for (var dog = 0; dog < dogs.length; dog++) {
          SharedPreferences.setMockInitialValues({});
          await t.pumpWidget(
            MaterialApp(
              theme: ThemeData(fontFamily: 'GowunDodum'),
              home: DogSelectPage(
                key: ValueKey(dog),
                initial: dog,
                onPick: (_) {},
              ),
            ),
          );
          await check('강아지 고르기 ${dogs[dog].name}');
        }
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(const UnseWatdaengApp());
        await check('강아지 고르기');
        await tap(find.text('콩이한테 볼래요'));
        await check('이름');
        await t.enterText(find.byType(TextField), '운세보는사람');
        for (final (screen, button) in [
          ('성별', '다음'),
          ('생일', '여자'),
          ('시간', '다음'),
          ('확인', '다음'),
        ]) {
          await t.ensureVisible(find.text(button));
          await tap(find.text(button));
          await check(screen);
        }

        // 나머지는 한 번에 다 그려지도록 긴 화면으로
        t.view.physicalSize = Size(width, 4000);
        for (final dog in [0, 2]) {
          SharedPreferences.setMockInitialValues({
            'dog': dog,
            if (dog == 2) 'nightNote': true, // 밤 알림을 켠 모습도 본다
            'profile': jsonEncode({
              'name': '운세보는사람',
              'male': false,
              'birth': '1995-05-05T08:30:00.000',
              'timeKnown': true,
            }),
          });
          SharedPreferences.resetStatic();
          await t.pumpWidget(const SizedBox());
          await t.pumpWidget(const UnseWatdaengApp());
          await check('오늘');
          for (var i = 0; i < 6; i++) {
            await tap(find.byType(LivelyDog));
            await check('오늘 대사 $i');
          }
          for (final a in ['재물운', '애정운', '직장·학업운', '건강운', '대인관계운']) {
            await tap(find.text(a));
          }
          await check('오늘 분야 펼침');
          await tap(find.byTooltip('운세 카드 공유'));
          await check('오늘 카드');
          await tap(find.byType(BackButton));

          await tap(find.text('운세 모음'));
          await check('운세 모음');
          for (final m in [
            '평생 사주풀이',
            '이번 달 운세',
            '${DateTime.now().year}년 운세',
            '재물운',
            '애정운',
            '직장·학업운',
            '건강운',
            '대인관계운',
            '좋은 날 달력',
          ]) {
            await tap(find.text(m));
            await check(m);
            await tap(find.byType(LivelyDog));
            await check('$m 대사');
            await tap(find.byType(BackButton));
          }
          await tap(find.text('궁합 보기'));
          await check('궁합 입력');
          await tap(find.text('음력'));
          await tap(find.byType(SwitchListTile));
          await check('궁합 입력 음력·시간');
          await t.enterText(
            find.byType(TextField),
            scale < 2 ? '궁합보는사람' : '궁합이는',
          );
          await tap(find.widgetWithText(FilledButton, '궁합 보기'));
          await check('궁합 결과');
          for (final r in ['친구', '직장 동료']) {
            await tap(find.text(r));
            await check('궁합 결과 $r');
          }
          await tap(find.text('궁합 카드 보내기'));
          await check('궁합 카드');
          await tap(find.byType(BackButton));
          await tap(find.byType(BackButton));
          await tap(find.text('내 사주'));
          await check('내 사주');
        }
        expect(
          problems,
          isEmpty,
          reason: '${problems.length}곳\n${problems.join('\n')}',
        );
      });
    }
  }
}
