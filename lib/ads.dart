import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob '운세왔댕' 의 '상단 배너' 광고 단위. 앱 ID 는 AndroidManifest·Info.plist 에 있다.
const _bannerAndroid = 'ca-app-pub-7446781962805745/9826876677';
const _bannerIos = 'ca-app-pub-7446781962805745/8500839211';

// Google 이 공개한 테스트 배너. 출시 빌드가 아니면 늘 이것을 쓴다
// (개발 중에 진짜 광고를 누르면 계정이 정지될 수 있다).
const _testAndroid = 'ca-app-pub-3940256099942544/6300978111';
const _testIos = 'ca-app-pub-3940256099942544/2934735716';

/// 출시 빌드도 테스트 광고로 볼 때: flutter build apk --release --dart-define=TEST_ADS=true
const _testAds = !kReleaseMode || bool.fromEnvironment('TEST_ADS');

String? bannerUnitId({bool test = _testAds}) => switch (defaultTargetPlatform) {
  TargetPlatform.android => test ? _testAndroid : _bannerAndroid,
  TargetPlatform.iOS => test ? _testIos : _bannerIos,
  _ => null,
};

/// 탭바 바로 위에 고정된 표준 배너(320×50). 세 탭이 하나를 같이 쓴다.
/// 불러오는 동안에도 자리를 잡아 두어 화면이 밀리지 않고(잘못 누름 방지), 못 불러오면 자리를 없애고 먹선만 둔다.
class BottomBanner extends StatefulWidget {
  const BottomBanner({super.key});

  /// 테스트와 스토어 스크린샷에서는 끈다
  static bool enabled = true;

  @override
  State<BottomBanner> createState() => _BottomBannerState();
}

class _BottomBannerState extends State<BottomBanner> {
  static Future<InitializationStatus>? _init;
  BannerAd? _ad;
  bool _loaded = false;
  late bool _failed = !BottomBanner.enabled || bannerUnitId() == null;

  @override
  void initState() {
    super.initState();
    if (!_failed) unawaited(_load());
  }

  void _fail(Object error) {
    debugPrint('배너를 불러오지 못함: $error');
    if (mounted) setState(() => _failed = true);
  }

  Future<void> _load() async {
    try {
      await (_init ??= MobileAds.instance.initialize());
      if (!mounted) return;
      _ad = BannerAd(
        adUnitId: bannerUnitId()!,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, e) {
            ad.dispose();
            _ad = null;
            _fail(e.message);
          },
        ),
      );
      await _ad!.load();
    } catch (e) {
      _init = null;
      _fail(e);
    }
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const Divider(); // 광고가 없으면 탭바 위에 먹선만
    return Padding(
      // 탭을 누르려다 광고를 누르지 않게 조금 띄운다
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: SizedBox(
        height: 50,
        child: Center(
          child: _loaded
              ? SizedBox(width: 320, height: 50, child: AdWidget(ad: _ad!))
              : null,
        ),
      ),
    );
  }
}
