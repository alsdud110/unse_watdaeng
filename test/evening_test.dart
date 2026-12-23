import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_watdaeng/evening.dart';
import 'package:unse_watdaeng/main.dart';
import 'package:unse_watdaeng/saju.dart';

class FakeNotifier extends EveningNotifier {
  bool allow = true;
  DateTime? launch;
  List<EveningNote>? notes;
  int? hour;
  @override
  Future<DateTime?> launchedFrom() async => launch;
  @override
  Future<bool> requestPermission() async => allow;
  @override
  Future<void> schedule(List<EveningNote> n, int h) async {
    notes = n;
    hour = h;
  }
}

final me = Profile('민영', false, DateTime(1995, 5, 5, 8, 30), true);

void main() {
  group('저녁 알림 문구', () {
    test('저녁마다 하나씩, 내용은 다음 날 운세', () {
      final notes = eveningNotes(dogs[0], me, DateTime(2026, 12, 23, 14), 21);
      expect(notes.length, 30);
      expect(notes.first.day, DateTime(2026, 12, 23));
      expect(notes[8].target, DateTime(2027, 1, 1)); // 해를 넘겨도 다음 날
      final saju = Saju.of(me);
      for (final (i, n) in notes.indexed) {
        expect(n.day, DateTime(2026, 12, 23 + i));
        expect(n.target, DateTime(2026, 12, 24 + i));
        final pf = dayFortune(saju, false, n.target);
        expect(n.body, contains('내일은 ${pf.total}점, ${dayTier(pf.total)}'));
        final top = pf.areas.map((a) => a.score).reduce((a, b) => a > b ? a : b);
        expect(pf.areas.any((a) => a.score == top && n.body.contains('${a.area.ko}운')), isTrue);
        expect('${n.title}${n.body}', isNot(contains('민영'))); // 잠금 화면에 이름을 띄우지 않는다
      }
      expect(notes.first.title, '콩이가 내일 운세를 물어왔어요');
    });

    test('이미 그 시각이 지났으면 내일 저녁부터', () {
      expect(eveningNotes(dogs[0], me, DateTime(2026, 12, 23, 21), 21).first.day, DateTime(2026, 12, 24));
      expect(eveningNotes(dogs[0], me, DateTime(2026, 12, 23, 20, 59), 21).first.day, DateTime(2026, 12, 23));
    });
  });

  group('화면', () {
    late FakeNotifier fake;
    Future<void> open(WidgetTester t, {int? evening}) async {
      eveningNotifier = fake;
      t.view.physicalSize = const Size(400, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({'dog': 0, 'profile': jsonEncode(me.toJson()), 'evening': ?evening});
      await t.pumpWidget(const UnseWatdaengApp());
      await t.pump();
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 1));
    }

    setUp(() => fake = FakeNotifier());
    Future<int?> saved() async => (await SharedPreferences.getInstance()).getInt('evening');

    testWidgets('켜면 9시로 예약, 시각을 바꾸면 다시 예약, 끄면 모두 취소', (t) async {
      await open(t);
      expect(fake.notes, isNull); // 켜기 전에는 아무것도 하지 않는다
      await t.tap(find.byType(Switch));
      await t.pump(const Duration(seconds: 1));
      expect((fake.notes!.length, fake.hour, await saved()), (30, 21, 21));

      await t.tap(find.text('8시'));
      await t.pump(const Duration(seconds: 1));
      expect((fake.hour, await saved()), (20, 20));

      await t.tap(find.byType(Switch));
      await t.pump(const Duration(seconds: 1));
      expect(fake.notes, isEmpty);
      expect(await saved(), isNull);
    });

    testWidgets('권한을 거절하면 꺼진 채로 안내한다', (t) async {
      fake.allow = false;
      await open(t);
      await t.tap(find.byType(Switch));
      await t.pump(const Duration(seconds: 1));
      expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(find.byType(SnackBar), findsOneWidget);
      expect((fake.notes, await saved()), (null, null));
    });

    testWidgets('알림을 누르면 내일 운세가 열리고, 지난 알림이면 오늘 탭', (t) async {
      final now = DateTime.now();
      fake.launch = DateTime(now.year, now.month, now.day + 1);
      await open(t, evening: 21);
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
      await open(t, evening: 21);
      await t.tap(find.byTooltip('강아지 바꾸기'));
      await t.pump(const Duration(seconds: 1));
      await t.drag(find.byType(PageView), const Offset(-350, 0));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('몽실한테 볼래요'));
      await t.pump(const Duration(seconds: 3));
      expect(fake.notes!.first.title, '몽실이 내일 운세를 물어왔어요');
    });
  });
}
