// 출시 후 아래 두 줄에 링크만 붙여 넣으면 공유 글에 자동으로 들어간다. 비어 있으면 "스토어에서 검색" 안내.
// iOS: App Store Connect > 나의 앱 > 운세왔댕 > 앱 정보 > Apple ID(숫자) → 'https://apps.apple.com/kr/app/id<숫자>'
// Android: Play 프로덕션 공개 후 → 'https://play.google.com/store/apps/details?id=com.unsewatdaeng.app'
const appStoreUrl = 'https://apps.apple.com/kr/app/id6851220368';
const playStoreUrl = 'https://play.google.com/store/apps/details?id=com.unsewatdaeng.app';

/// 공유 글 맨 아래 줄. 받는 사람 폰을 모르니 있는 링크는 다 붙인다.
String storeFooter({String ios = appStoreUrl, String android = playStoreUrl}) {
  assert(
    ios.isEmpty || ios.startsWith('https://apps.apple.com/'),
    'App Store 링크가 아니에요: $ios',
  );
  assert(
    android.isEmpty || android.startsWith('https://play.google.com/'),
    'Play 스토어 링크가 아니에요: $android',
  );
  if (ios.isEmpty && android.isEmpty) return '운세왔댕 - 앱스토어·플레이스토어에서 검색';
  return [
    '운세왔댕 받기',
    if (ios.isNotEmpty) '아이폰 $ios',
    if (android.isNotEmpty) '안드로이드 $android',
    if (ios.isEmpty) '아이폰은 앱스토어에서 「운세왔댕」 검색',
    if (android.isEmpty) '안드로이드는 플레이스토어에서 「운세왔댕」 검색',
  ].join('\n');
}

/// 개인정보 처리방침(docs/privacy/index.html 을 GitHub Pages 로 공개한 주소). 스토어 등록에도 같은 주소.
const privacyUrl = 'https://alsdud110.github.io/unse_watdaeng/privacy/';
