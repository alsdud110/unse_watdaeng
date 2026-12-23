import 'package:flutter_test/flutter_test.dart';
import 'package:unse_watdaeng/store_links.dart';

void main() {
  const ios = 'https://apps.apple.com/kr/app/id1234567890';
  const android =
      'https://play.google.com/store/apps/details?id=com.unsewatdaeng.app';

  test('링크가 없으면 검색 안내', () {
    expect(storeFooter(ios: '', android: ''), '운세왔댕 - 앱스토어·플레이스토어에서 검색');
  });

  test('둘 다 있으면 둘 다 붙인다', () {
    final f = storeFooter(ios: ios, android: android);
    expect(f, contains(ios));
    expect(f, contains(android));
    expect(f, isNot(contains('검색')));
  });

  test('하나만 있으면 그 링크 + 다른 쪽은 검색 안내', () {
    final f = storeFooter(ios: ios, android: '');
    expect(f, contains(ios));
    expect(f, contains('안드로이드는 플레이스토어에서'));
  });

  test('엉뚱한 링크를 넣으면 개발 중에 바로 알린다', () {
    expect(
      () => storeFooter(ios: 'https://example.com', android: ''),
      throwsAssertionError,
    );
  });

  test('지금 앱에 넣은 링크도 형식이 맞다', () => storeFooter());
}
