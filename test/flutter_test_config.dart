import 'dart:async';

import 'package:unse_watdaeng/ads.dart';

/// 테스트에는 광고 플러그인이 없으므로 배너를 끈다
Future<void> testExecutable(FutureOr<void> Function() main) async {
  BottomBanner.enabled = false;
  await main();
}
