import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
