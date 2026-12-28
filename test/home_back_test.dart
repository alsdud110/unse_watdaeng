import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_watdaeng/main.dart';

Future<void> settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(seconds: 2)); // 화면 전환·운세 공개 타이머가 끝날 만큼
}

void main() {
  setUp(() {
    // 아이폰 크기 화면
    final v = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    v.physicalSize = const Size(1179, 2556);
    v.devicePixelRatio = 3;
  });

  testWidgets('운세 화면에서 강아지 바꾸기·정보 수정을 눌러도 뒤로 가면 그대로 돌아온다', (t) async {
    SharedPreferences.setMockInitialValues({
      'dog': 4,
      'profile': jsonEncode({'name': '민영', 'male': false, 'birth': '1995-05-05T08:30:00.000', 'timeKnown': true}),
    });
    await t.pumpWidget(const UnseWatdaengApp());
    await settle(t);
    expect(find.byType(FortunePage), findsOneWidget);

    await t.tap(find.byTooltip('내 정보 수정'));
    await settle(t);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.widgetWithText(TextField, '민영'), findsOneWidget); // 기존 값이 채워져 있음
    await t.tap(find.byTooltip('뒤로'));
    await settle(t);
    expect(find.byType(FortunePage), findsOneWidget);

    await t.tap(find.byTooltip('강아지 바꾸기'));
    await settle(t);
    expect(find.byType(DogSelectPage), findsOneWidget);
    expect(find.text('감자한테 볼래요'), findsOneWidget); // 지금 강아지에서 시작
    await t.tap(find.byTooltip('뒤로'));
    await settle(t);
    expect(find.byType(FortunePage), findsOneWidget);
  });

  testWidgets('처음 입력 중에 뒤로 가면 강아지 고르기로 돌아간다', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const UnseWatdaengApp());
    await settle(t);
    expect(find.byTooltip('뒤로'), findsNothing); // 처음엔 돌아갈 곳이 없음

    await t.tap(find.text('콩이한테 볼래요'));
    await settle(t);
    expect(find.byType(ProfilePage), findsOneWidget);
    await t.tap(find.byTooltip('뒤로'));
    await settle(t);
    expect(find.byType(DogSelectPage), findsOneWidget);
  });

  testWidgets('운세 모음: 이번 달·분야별·달력·궁합 화면이 열린다', (t) async {
    SharedPreferences.setMockInitialValues({
      'dog': 0,
      'profile': jsonEncode({'name': '민영', 'male': false, 'birth': '1995-05-05T08:30:00.000', 'timeKnown': true}),
    });
    await t.pumpWidget(const UnseWatdaengApp());
    await settle(t);
    expect(find.text('분야별 운세'), findsOneWidget); // 오늘 탭에 분야별 운세
    expect(find.text('재물운'), findsOneWidget);

    await t.tap(find.text('운세 모음'));
    await settle(t);
    for (final (menu, sees) in [('평생 사주풀이', '타고난 성향'), ('이번 달 운세', '분야별 운세'), ('애정운', '앞으로 7일 흐름'), ('좋은 날 달력', '좋은 날 달력')]) {
      await t.scrollUntilVisible(find.text(menu), 200);
      await t.tap(find.text(menu));
      await settle(t);
      expect(find.byType(BackButton), findsOneWidget, reason: menu);
      expect(find.text(sees), findsWidgets, reason: menu);
      await t.tap(find.byType(BackButton));
      await settle(t);
    }

    await t.scrollUntilVisible(find.text('궁합 보기'), 200);
    await t.tap(find.text('궁합 보기'));
    await settle(t);
    await t.enterText(find.byType(TextField), '지훈');
    await t.tap(find.widgetWithText(FilledButton, '궁합 보기'));
    await settle(t);
    expect(find.text('둘 사이 풀이'), findsOneWidget);
    // 결과를 보면서 관계를 바꾸면 그 관계 풀이로 바뀐다
    // 줄바꿈용 숨은 글자(U+2060)를 빼고 찾는다
    final month = find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').replaceAll('\u2060', '').contains('태어난 달'),
        skipOffstage: false);
    expect(month, findsNothing);
    await t.scrollUntilVisible(find.text('직장 동료'), -200);
    await t.tap(find.text('직장 동료'));
    await settle(t);
    await t.scrollUntilVisible(find.text('둘 사이 풀이'), 200);
    await settle(t);
    expect(month, findsOneWidget);
  });

  testWidgets('내 사주 탭 맨 아래에 개인정보 처리방침 링크가 있다', (t) async {
    SharedPreferences.setMockInitialValues({
      'dog': 0,
      'profile': jsonEncode({'name': '민영', 'male': false, 'birth': '1995-05-05T08:30:00.000', 'timeKnown': true}),
    });
    await t.pumpWidget(const UnseWatdaengApp());
    await settle(t);
    await t.tap(find.text('내 사주'));
    await settle(t);
    await t.scrollUntilVisible(find.text('개인정보 처리방침'), 200);
    expect(find.widgetWithText(TextButton, '개인정보 처리방침'), findsOneWidget);
  });

  testWidgets('한 번 본 오늘 운세는 탭이나 다른 화면에 다녀와도 다시 고민하지 않는다', (t) async {
    Finder thinking() => find.byWidgetPredicate((w) => w is SpeechBubble && w.text.contains('펼쳐보는 중'));
    SharedPreferences.setMockInitialValues({
      'dog': 4,
      'profile': jsonEncode({'name': '민영', 'male': false, 'birth': '1995-05-05T08:30:00.000', 'timeKnown': true}),
    });
    await t.pumpWidget(const UnseWatdaengApp());
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(thinking(), findsOneWidget); // 처음 한 번은 고민한다
    await t.pump(const Duration(seconds: 2));
    expect(thinking(), findsNothing);

    await t.tap(find.text('내 사주'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('오늘'));
    await t.pump(const Duration(milliseconds: 100));
    expect(thinking(), findsNothing);
    expect(find.text('재물운'), findsOneWidget);

    await t.tap(find.byTooltip('강아지 바꾸기'));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byTooltip('뒤로')); // 바꾸지 않고 돌아옴
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 400));
    expect(thinking(), findsNothing);

    await t.tap(find.byTooltip('강아지 바꾸기'));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 1));
    await t.drag(find.byType(PageView), const Offset(300, 0));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.textContaining('한테 볼래요').hitTestable());
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 400));
    expect(thinking(), findsOneWidget); // 새 강아지는 새로 봐 준다
    await t.pump(const Duration(seconds: 2));
  });
}
