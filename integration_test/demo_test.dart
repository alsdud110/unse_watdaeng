// 시연 영상용: 시뮬레이터에서 실제로 화면을 눌러 가며 전체 흐름을 보여 준다.
// 녹화: xcrun simctl io booted recordVideo --codec=h264 demo.mp4 & 후
//       flutter test integration_test/demo_test.dart -d <시뮬레이터>
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_watdaeng/main.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive; // 애니메이션을 실제 속도로

  testWidgets('운세왔댕 시연', (t) async {
    Future<void> wait(int ms) async {
      await Future.delayed(Duration(milliseconds: ms));
      await t.pump();
    }

    Future<void> tap(Finder f, {int after = 1200}) async {
      await t.ensureVisible(f.first);
      await wait(300);
      await t.tap(f.first);
      await wait(after);
    }

    Future<void> scroll(double dy, {int after = 1200}) async {
      await t.fling(find.byType(Scrollable).last, Offset(0, -dy), 800);
      await wait(after);
    }

    await (await SharedPreferences.getInstance()).clear();
    await t.pumpWidget(const UnseWatdaengApp());
    await wait(2500);

    // 강아지 고르기: 넘겨 보고 쓰다듬기
    for (var i = 0; i < 4; i++) {
      await t.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await wait(1300);
    }
    await tap(find.byType(LivelyDog).last, after: 1500); // 감자 쓰다듬기
    await tap(find.text('감자한테 볼래요'), after: 1800);

    // 대화형 정보 입력
    await t.enterText(find.byType(TextField), '민영');
    await wait(1200);
    await tap(find.text('다음'), after: 1800);
    await tap(find.text('여자'), after: 1800);
    await t.drag(find.byType(CupertinoDatePicker), const Offset(0, -120));
    await wait(1500);
    await tap(find.text('다음'), after: 1800);
    await t.drag(find.byType(CupertinoDatePicker), const Offset(0, -80));
    await wait(1500);
    await tap(find.text('다음'), after: 2500);
    await tap(find.text('네, 맞아요'), after: 4500); // 고민 → 결과 공개

    // 오늘 탭: 쓰다듬기, 분야별 운세 펼치기
    await tap(find.byType(LivelyDog).first, after: 2000);
    await scroll(500);
    await tap(find.text('재물운'), after: 1800);
    await tap(find.text('애정운'), after: 1800);
    await scroll(600, after: 2000);

    // 운세 모음
    await tap(find.text('운세 모음'), after: 1800);
    await tap(find.text('평생 사주풀이'), after: 3000);
    await scroll(600, after: 1500);
    await scroll(600, after: 1500);
    await tap(find.byType(BackButton), after: 1200);
    await tap(find.text('이번 달 운세'), after: 3000);
    await scroll(500, after: 1500);
    await tap(find.byType(BackButton), after: 1200);
    // 분야별 운세 5개 모두
    for (final a in ['재물운', '애정운', '직장·학업운', '건강운', '대인관계운']) {
      await t.ensureVisible(find.text(a).first);
      await wait(600);
      await tap(find.text(a), after: 3000);
      await scroll(400, after: 1800);
      await tap(find.byType(BackButton), after: 1200);
    }
    await t.scrollUntilVisible(find.text('좋은 날 달력'), -200);
    await tap(find.text('좋은 날 달력'), after: 3000);
    await scroll(300, after: 1500);
    await tap(find.text('4').last, after: 3000); // 달력의 날짜 누르기
    await tap(find.byType(BackButton), after: 1000);
    await tap(find.byType(BackButton), after: 1200);
    await t.scrollUntilVisible(find.text('궁합 보기'), 200);
    await tap(find.text('궁합 보기'), after: 2000);
    await t.enterText(find.byType(TextField), '지훈');
    await wait(1000);
    await tap(find.widgetWithText(FilledButton, '궁합 보기'), after: 3500);
    await scroll(400, after: 2000);
    await tap(find.byType(BackButton), after: 1200);

    // 내 사주
    await tap(find.text('내 사주'), after: 2500);
    await scroll(500, after: 2500);
  });
}
