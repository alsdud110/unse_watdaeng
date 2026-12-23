import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_watdaeng/main.dart';
import 'package:unse_watdaeng/saju.dart';

void main() {
  // 눌러 본 적 없는 상태가 필요해서 맨 먼저 돈다
  testWidgets('"톡 눌러보세요"는 한 번 누르면 다음 화면부터 안 나온다(온보딩은 늘 보임)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    Future<void> open({bool keep = false}) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: DogTalk(key: UniqueKey(), dog: dogs[0], lines: const ['가'], keepHint: keep))));
      await tester.pump(const Duration(seconds: 1));
    }

    // 줄바꿈용 숨은 글자(U+2060)를 빼고 찾는다
    final hint = find.byWidgetPredicate((w) => w is Text && (w.data ?? '').replaceAll('\u2060', '').contains('톡 눌러보세요'));
    await open();
    expect(hint, findsOneWidget);
    await tester.tap(find.byType(LivelyDog));
    await tester.pump(const Duration(seconds: 1));
    expect((await SharedPreferences.getInstance()).getBool('petted'), true);
    await open();
    expect(hint, findsNothing);
    await open(keep: true);
    expect(hint, findsOneWidget);
  });

  testWidgets('강아지를 누르면 다음 대사로 넘어가고 끝나면 처음으로 돈다', (tester) async {
    final d = dogs[0];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: DogTalk(dog: d, lines: const ['첫째', '둘째']))));
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('첫째'), findsOneWidget);

    await tester.tap(find.byType(LivelyDog));
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('둘째'), findsOneWidget);

    await tester.tap(find.byType(LivelyDog));
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('첫째'), findsOneWidget);
  });

  test('점수에 따라 표정: 78↑ happy, 62↓ sad, 그 사이 기본', () {
    expect(moodFor(78), 'happy');
    expect(moodFor(77), isNull);
    expect(moodFor(63), isNull);
    expect(moodFor(62), 'sad');
  });

  test('다섯 마리 모두 분야별 그림과 한복 그림이 있다', () {
    for (final d in dogs) {
      for (final pose in [...Area.values.map((a) => a.name), 'hanbok']) {
        expect(File('assets/dogs/${d.image}_$pose.webp').existsSync(), isTrue, reason: '${d.image}_$pose');
      }
    }
  });
}
