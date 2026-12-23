import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_watdaeng/main.dart';

Future<void> settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(seconds: 2));
}

/// 화면에 보이는 글로 찾기(줄바꿈용 보이지 않는 글자 U+2060 은 빼고)
Finder seen(String s) => find.byWidgetPredicate(
  (w) => w is Text && (w.data ?? w.textSpan!.toPlainText()).replaceAll('\u2060', '').contains(s),
  description: '"$s" 가 보이는 글',
);

void main() {
  setUp(() {
    final v = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    v.physicalSize = const Size(1179, 2556);
    v.devicePixelRatio = 3;
    SharedPreferences.setMockInitialValues({
      'dog': 4,
      'profile': jsonEncode({
        'name': '민영',
        'male': false,
        'birth': '1995-05-05T08:30:00.000',
        'timeKnown': true,
      }),
    });
  });

  testWidgets('오늘 운세 카드: 이름이 들어가고, 끄면 "나"로 바뀌며 생일은 안 나온다', (t) async {
    await t.pumpWidget(const UnseWatdaengApp());
    await settle(t);
    await t.tap(find.byTooltip('운세 카드 공유'));
    await settle(t);
    expect(find.text('오늘 운세 카드'), findsOneWidget);
    expect(seen('민영의 오늘은'), findsWidgets);
    expect(seen('1995'), findsNothing);

    await t.tap(find.text('카드에 이름 넣기'));
    await settle(t);
    expect(seen('민영'), findsNothing);
    expect(seen('나의 오늘은'), findsWidgets);
    expect(find.text('공유하기'), findsOneWidget);
  });

  testWidgets('궁합 결과에서 궁합 카드로 간다: 두 이름과 점수', (t) async {
    await t.pumpWidget(const UnseWatdaengApp());
    await settle(t);
    await t.tap(find.text('운세 모음'));
    await settle(t);
    await t.scrollUntilVisible(find.text('궁합 보기'), 300);
    await t.tap(find.text('궁합 보기'));
    await settle(t);
    await t.enterText(find.byType(TextField), '지훈');
    await t.tap(find.widgetWithText(FilledButton, '궁합 보기'));
    await settle(t);
    await t.scrollUntilVisible(find.text('궁합 카드 보내기'), 300);
    await t.tap(find.text('궁합 카드 보내기'));
    await settle(t);
    expect(find.text('궁합 카드'), findsOneWidget);
    expect(seen('민영 × 지훈'), findsOneWidget);
  });

  testWidgets('상대 이름을 안 쓰면 "그 사람과는"(님을 붙이지 않는다)', (t) async {
    await t.pumpWidget(const UnseWatdaengApp());
    await settle(t);
    await t.tap(find.text('운세 모음'));
    await settle(t);
    await t.scrollUntilVisible(find.text('궁합 보기'), 300);
    await t.tap(find.text('궁합 보기'));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, '궁합 보기'));
    await settle(t);
    expect(seen('그 사람과는'), findsOneWidget);
  });
}
