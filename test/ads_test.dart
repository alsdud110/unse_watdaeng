import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_watdaeng/ads.dart';
import 'package:unse_watdaeng/main.dart';

void main() {
  test('출시 빌드가 아니면 테스트 광고, 출시 빌드는 우리 광고 단위', () {
    const ours = 'ca-app-pub-7446781962805745', google = 'ca-app-pub-3940256099942544';
    final ids = <String>{};
    for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
      debugDefaultTargetPlatformOverride = p;
      expect(bannerUnitId(), startsWith('$google/'));
      expect(bannerUnitId(test: false), matches('^$ours/\\d{10}\$'));
      ids.add(bannerUnitId(test: false)!);
    }
    debugDefaultTargetPlatformOverride = null;
    expect(ids, hasLength(2));
    for (final f in ['android/app/src/main/AndroidManifest.xml', 'ios/Runner/Info.plist']) {
      expect(File(f).readAsStringSync(), matches(RegExp('$ours~\\d{10}')));
    }
  });

  testWidgets('배너는 세 탭 모두 탭바 바로 위에 하나만 있다', (t) async {
    SharedPreferences.setMockInitialValues({
      'dog': 0,
      'profile': jsonEncode({
        'name': '운세보는사람',
        'male': false,
        'birth': '1995-05-05T08:30:00.000',
        'timeKnown': true,
      }),
    });
    await t.pumpWidget(const UnseWatdaengApp());
    await t.pump(const Duration(seconds: 4));
    for (final tab in ['오늘', '운세 모음', '내 사주']) {
      await t.tap(find.text(tab).last);
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(BottomBanner), findsOneWidget);
      expect(t.getRect(find.byType(BottomBanner)).bottom, t.getRect(find.byType(NavigationBar)).top);
      expect(find.ancestor(of: find.byType(BottomBanner), matching: find.byType(Scrollable)), findsNothing);
    }
  });
}
