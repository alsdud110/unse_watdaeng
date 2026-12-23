import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_watdaeng/evening.dart';
import 'package:unse_watdaeng/main.dart';
import 'package:unse_watdaeng/motion.dart';

import 'evening_test.dart' show FakeNotifier;

void main() {
  testWidgets('스낵바: 올라왔다가 스스로 사라지고, 새 것이 뜨면 앞의 것은 바로 비킨다', (t) async {
    late BuildContext context;
    await t.pumpWidget(MaterialApp(
      home: Builder(builder: (c) {
        context = c;
        return const Scaffold();
      }),
    ));
    showAppSnack(context, '첫째');
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('첫째'.split('').join('\u2060')), findsOneWidget);
    showAppSnack(context, '둘째');
    await t.pump();
    expect(find.text('첫째'.split('').join('\u2060')), findsNothing);
    expect(find.text('둘째'.split('').join('\u2060')), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1600));
    await t.pumpAndSettle();
    expect(find.text('둘째'.split('').join('\u2060')), findsNothing);
  });

  testWidgets('동작 줄이기면 글자가 처음부터 다 보인다', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Column(children: [
          WordRise('정인의 날', style: TextStyle()),
          BlurInText('찰떡궁합', style: TextStyle()),
          LineStagger([Text('제목')]),
        ]),
      ),
    ));
    expect(t.widgetList<Opacity>(find.byType(Opacity)).map((o) => o.opacity).toSet(), {1.0});
  });

  testWidgets('사주 기둥 넷은 폭과 높이가 같다(태어난 시간을 몰라도), 끝까지 밀어도 화면이 늘어나지 않는다', (t) async {
    t.view.physicalSize = const Size(411, 891);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    eveningNotifier = FakeNotifier();
    SharedPreferences.setMockInitialValues({
      'dog': 0,
      'profile': jsonEncode({'name': '콩', 'male': true, 'birth': '1995-05-05T12:00:00.000', 'timeKnown': false}),
    });
    await t.pumpWidget(const UnseWatdaengApp());
    await t.pump(const Duration(seconds: 2));
    await t.tap(find.text('내 사주'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('모름'), findsNWidgets(2));
    for (final s in ['(1995년)', '(5월)', '(5일)', '(모름)']) {
      expect(find.text(s), findsOneWidget);
    }
    final boxes = [
      for (final label in ['해', '달', '날', '시간'])
        t.getSize(find.descendant(
          of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
          matching: find.byType(Container),
        ).first),
    ];
    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    expect(boxes.toSet().length, 1);
    expect(boxes.first.width, closeTo((411 - 48 - 24) / 4, 0.5)); // 빈틈 없이 폭을 채운다
  });
}
