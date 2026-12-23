import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unse_watdaeng/main.dart';

void main() {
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
}
