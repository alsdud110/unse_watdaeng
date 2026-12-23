import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unse_watdaeng/birth_wheel.dart';
import 'package:unse_watdaeng/main.dart';
import 'package:unse_watdaeng/saju.dart';

Future<void> settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('강아지가 하나씩 묻는다: 이름 → 성별 → 생일(휠) → 시간(휠) → 확인', (t) async {
    t.view.physicalSize = const Size(1179, 2556); // iPhone 크기
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    Profile? saved;
    await t.pumpWidget(MaterialApp(
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ProfilePage(dog: dogs[0], onSave: (p) => saved = p),
    ));
    await settle(t);

    await t.enterText(find.byType(TextField), '민영');
    await t.tap(find.text('다음'));
    await settle(t);
    await t.tap(find.text('여자'));
    await settle(t);
    expect(find.byType(CupertinoDatePicker), findsOneWidget); // 생일 휠
    expect(find.byType(DatePickerDialog), findsNothing);
    await t.tap(find.text('다음'));
    await settle(t);
    expect(find.byType(CupertinoDatePicker), findsOneWidget); // 시간 휠
    expect(find.text('오후'), findsWidgets);
    await t.tap(find.text('시간은 몰라요'));
    await settle(t);
    await t.tap(find.text('네, 맞아요'));
    await settle(t);

    expect(saved!.name, '민영');
    expect(saved!.male, isFalse);
    expect(saved!.timeKnown, isFalse);
    expect(DateUtils.dateOnly(saved!.birth), DateTime(1995, 1, 1));
  });

  testWidgets('음력 2월 30일을 휠로 골라 저장할 수 있다', (t) async {
    t.view.physicalSize = const Size(1179, 2556);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    // 2월이 30일까지 있는 해
    final y = [for (var y = 1990; y < 2010; y++) if (lunarMonthDays(y, 2, false) == 30) y].first;
    Profile? saved;
    await t.pumpWidget(MaterialApp(
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ProfilePage(
        dog: dogs[0],
        initial: Profile('민영', false, DateTime(y, 2, 28, 12), false),
        onSave: (p) => saved = p,
      ),
    ));
    await settle(t);
    await t.tap(find.text('다음'));
    await settle(t);
    await t.tap(find.text('여자'));
    await settle(t);
    await t.tap(find.text('음력'));
    await settle(t);
    final days = find.descendant(of: find.byType(LunarDatePicker), matching: find.byType(CupertinoPicker)).last;
    final c = t.widget<CupertinoPicker>(days).scrollController!;
    c.animateToItem(c.selectedItem + 2, duration: const Duration(milliseconds: 200), curve: Curves.linear);
    await settle(t);
    await settle(t);
    await t.tap(find.text('다음'));
    await settle(t);
    await t.tap(find.text('시간은 몰라요'));
    await settle(t);
    await t.tap(find.text('네, 맞아요'));
    await settle(t);
    expect(DateUtils.dateOnly(saved!.birth), lunarToSolar(y, 2, 30, false));
  });

  testWidgets('강아지와 다음 버튼은 단계가 바뀌어도 제자리, 키보드가 올라와도 다 보인다', (t) async {
    for (final size in const [Size(360, 740), Size(411, 891)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        key: UniqueKey(),
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: ProfilePage(dog: dogs[2], onSave: (_) {}),
      ));
      await settle(t);
      Rect next() => t.getRect(find.widgetWithText(FilledButton, '다음'));
      Rect dog() => t.getRect(find.byType(LivelyDog));
      final (dog0, next0) = (dog(), next());
      expect(next0.bottom, greaterThan(size.height - 40)); // 맨 아래

      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await settle(t);
      final top = size.height - 300;
      expect(next().bottom, lessThanOrEqualTo(top));
      expect(t.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(next().top));
      expect(t.getRect(find.byType(SpeechBubble)).top, greaterThanOrEqualTo(56));
      t.view.resetViewInsets();

      await t.enterText(find.byType(TextField), '콩');
      await t.tap(find.text('다음'));
      await settle(t);
      expect(dog(), dog0);
      await t.tap(find.text('여자'));
      await settle(t);
      expect((dog(), next()), (dog0, next0));
      expect(t.getRect(find.byType(CupertinoDatePicker)).bottom, lessThanOrEqualTo(next0.top));
      await t.tap(find.text('다음'));
      await settle(t);
      expect((dog(), next()), (dog0, next0));
      expect(t.getRect(find.text('시간은 몰라요')).bottom, lessThanOrEqualTo(next0.top));
      await t.tap(find.text('다음'));
      await settle(t);
      expect(dog().center.dx, dog0.center.dx);
      expect(dog().top, closeTo(dog0.top, 24)); // 확인 문장이 길면 말풍선만큼만
    }
  });
}
