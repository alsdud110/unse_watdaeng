import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_watdaeng/evening.dart';
import 'package:unse_watdaeng/line_break.dart';
import 'package:unse_watdaeng/main.dart';
import 'package:unse_watdaeng/saju.dart';

class FakeNotifier extends EveningNotifier {
  bool allow = true;
  DateTime? launch;
  List<EveningNote>? notes;
  @override
  Future<DateTime?> launchedFrom() async => launch;
  @override
  Future<bool> requestPermission() async => allow;
  @override
  Future<void> schedule(List<EveningNote> n) async => notes = n;
}

final me = Profile('민영', false, DateTime(1995, 5, 5, 8, 30), true);

void main() {
  group('밤 알림 문구', () {
    test('밤마다 하나씩, 내용은 다음 날 운세이고 날짜가 꼭 들어간다', () {
      final saju = Saju.of(me);
      for (final dog in dogs) {
        final notes = eveningNotes(dog, me, DateTime(2026, 12, 23, 14), count: 365);
        for (final (i, n) in notes.indexed) {
          expect((n.day, n.target), (DateTime(2026, 12, 23 + i), DateTime(2026, 12, 24 + i)));
          expect(n.body, contains('내일(${n.target.day}일)'));
          expect(n.body, isNot(matches(r'[{}]'))); // 채우지 않은 자리가 없다
          expect(noteTitles[dog.image], contains(n.title));
          expect('${n.title}${n.body}', isNot(contains('민영'))); // 잠금 화면에 이름을 띄우지 않는다

          final pf = dayFortune(saju, false, n.target);
          final points = RegExp(r'(\d+)점').firstMatch(n.body);
          if (points != null) expect(points[1], '${pf.total}');
          // 좋은 날·쉬어 가는 날 문구는 그 점수대에만
          if (n.body.contains('좋은 날!') || n.body.contains('운 좋은 날')) expect(pf.total, greaterThanOrEqualTo(goodScore));
          if (n.body.contains('쉬어 가는')) expect(pf.total, lessThanOrEqualTo(badScore));
        }
      }
    });

    test('이틀 연속 같은 문구가 없고 한 달 내내 다양하다', () {
      for (final dog in dogs) {
        final notes = eveningNotes(dog, me, DateTime(2026, 12, 23, 14));
        String shape(EveningNote n) => n.body.replaceAll(RegExp(r'\d+'), '');
        for (var i = 1; i < notes.length; i++) {
          expect(notes[i].title, isNot(notes[i - 1].title));
          expect(shape(notes[i]), isNot(shape(notes[i - 1])));
        }
        expect({for (final n in notes) '${n.title}${n.body}'}.length, notes.length);
      }
    });

    test('밤 11시가 지났으면 내일 밤부터', () {
      expect(eveningNotes(dogs[0], me, DateTime(2026, 12, 23, 23)).first.day, DateTime(2026, 12, 24));
      expect(eveningNotes(dogs[0], me, DateTime(2026, 12, 23, 22, 59)).first.day, DateTime(2026, 12, 23));
    });
  });

  group('화면', () {
    late FakeNotifier fake;
    Future<void> open(WidgetTester t, {bool on = false}) async {
      eveningNotifier = fake;
      t.view.physicalSize = const Size(400, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({'dog': 0, 'profile': jsonEncode(me.toJson()), 'nightNote': on});
      await t.pumpWidget(const UnseWatdaengApp());
      await t.pump();
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 1));
    }

    setUp(() => fake = FakeNotifier());
    Future<bool?> saved() async => (await SharedPreferences.getInstance()).getBool('nightNote');

    testWidgets('켜면 30일치 예약, 끄면 모두 취소', (t) async {
      await open(t);
      expect(fake.notes, isNull); // 켜기 전에는 아무것도 하지 않는다
      await t.tap(find.byType(Switch));
      await t.pump(const Duration(seconds: 1));
      expect((fake.notes!.length, await saved()), (30, true));

      await t.tap(find.byType(Switch));
      await t.pump(const Duration(seconds: 1));
      expect(fake.notes, isEmpty);
      expect(await saved(), isFalse);
    });

    testWidgets('권한을 거절하면 꺼진 채로 안내한다', (t) async {
      fake.allow = false;
      await open(t);
      await t.tap(find.byType(Switch));
      await t.pump(const Duration(seconds: 1));
      expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(find.byWidgetPredicate((w) => w is FlowText && w.text.startsWith('알림이 꺼져 있어요')), findsOneWidget);
      expect((fake.notes, await saved()), (null, false));
    });

    testWidgets('알림을 누르면 내일 운세가 열리고, 지난 알림이면 오늘 탭', (t) async {
      final now = DateTime.now();
      fake.launch = DateTime(now.year, now.month, now.day + 1);
      await open(t, on: true);
      expect(find.text('내일 운세'), findsOneWidget);
      fake.onOpen!(fake.launch!); // 같은 알림이 두 번 전해져도 화면은 하나
      await t.pump(const Duration(seconds: 1));
      expect(fake.notes!.length, 30); // 앱을 열 때마다 다시 채운다
      await t.tap(find.byType(BackButton));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('내일 운세'), findsNothing);

      fake.onOpen!(DateTime(now.year, now.month, now.day));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('내일 운세'), findsNothing);
    });

    testWidgets('강아지를 바꾸면 그 강아지 말투로 다시 예약', (t) async {
      await open(t, on: true);
      await t.tap(find.byTooltip('강아지 바꾸기'));
      await t.pump(const Duration(seconds: 1));
      await t.drag(find.byType(PageView), const Offset(-350, 0));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('몽실한테 볼래요'));
      await t.pump(const Duration(seconds: 3));
      expect(noteTitles['mongsil'], contains(fake.notes!.first.title));
    });
  });
}
