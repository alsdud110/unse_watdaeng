# 운세왔댕 — CLAUDE.md

"운세왔댕 - 강아지가 봐주는 오늘의 운세". 강아지 5마리 중 하나를 고르면 그 강아지 말투로 오늘의 운세와 사주팔자를 보여주는 Flutter 앱. 상태: 출시 전.

- 번들 ID(iOS·Android): `com.unsewatdaeng.app` · Dart 패키지명: `unse_watdaeng`
- 홈 화면 이름: 운세왔댕 · 스토어 이름: 운세왔댕 - 강아지가 봐주는 오늘의 운세

## 흐름
처음 실행 → 강아지 선택 → 정보 입력(강아지가 한 화면에 하나씩 묻는 대화형: 이름 → 성별 → 양력/음력·윤달·생일 휠 → 시간 휠/모름 → "맞아요?" 확인) → 운세 화면(아래 탭: 오늘 / 운세 모음 / 내 사주).
운세 모음: 이번 달 · 올해 · 신년(11~12월에만) 운세, 분야별 운세 5개(오늘부터 7일 흐름 막대(오늘·내일·요일) + 오늘·이번 달·올해), 좋은 날 달력(날마다 총운, 누르면 그날 운세), 궁합.
앱바 🐾 = 강아지 다시 고르기, ✏️ = 정보 다시 입력, 공유(오늘 탭) = 오늘 운세 카드.
공유: 오늘 운세 카드(앱바·오늘 탭 아래 버튼)와 궁합 카드(궁합 결과). `_ShareCard` 360×450(4:5)을 `RepaintBoundary` 로 1080×1350 PNG 로 찍어 `share_plus` 로 보낸다. 카드 = 강아지(표정) + 말풍선 + 도장 점수 + 다섯 강아지 줄(설치 호기심). 이름은 끌 수 있고 생일은 넣지 않는다. 스토어 링크는 `lib/store_links.dart` 의 `appStoreUrl`·`playStoreUrl` 두 줄에만 넣는다(비어 있으면 검색 안내, 하나만 있으면 그 링크 + 다른 쪽 검색 안내). 저장은 `shared_preferences`(`dog`, `profile` JSON, `nightNote` 알림 켜짐)만, 서버 없음.

## 파일
- `lib/saju.dart` — 계산과 풀이 문구 전부
  - 만세력: `lunar` 패키지의 `EightChar`(절기 기준 년·월주, 음력·윤달 변환). 결과 한자를 `Pillar`(천간·지지 인덱스)로 바꿔 씀
  - 십신·오행은 직접 계산(`tenGodGroup`: 0 비겁, 1 식상, 2 재성, 3 관성, 4 인성)
  - 기간 기둥: 일진 `todayPillar` · 월운 `monthPillar` · 세운 `yearPillar`. 기간 운세 `dayFortune`/`monthFortune`/`yearFortune` → `PeriodFortune`(총운 + 분야 5개 `AreaFortune` + 행운 음식·물건 + 조심할 것)
  - 분야 점수: 기간 천간 십신별 기본점(`areaBase`, 애정은 남녀 별도: 여자 관성·남자 재성이 연인 별), 지지 십신 가산 +5, 도화 +12(애정), 건강은 부족 오행 +10/과다 −8, 일지 육합 +10 / 충 −12, 시드 ±5, 30~99. 총운 = 가중 평균. 같은 입력이면 같은 결과
  - 궁합 `compat(나, 상대, Relation, male, otherMale)`: 관계마다 보는 곳과 점수표가 다르다(`_compatGan`·`_compatZhi`, 말만 바꾸지 않는다: 대표 결정). 애인 = 천간합·배우자 별(남 재성, 여 관성, 동성은 별점 없음)·일지(배우자 자리)·도화 +4 / 친구 = 비겁(친구 별)·띠를 크게, 일지는 작게 / 직장 동료 = 인성·식상·월지(일 자리), 비겁은 경쟁 −4. 공통: 서로 부족한 오행 보완. 두 사람을 바꿔 봐도 점수가 같다. 결과 화면에서도 관계를 바꿔 볼 수 있다
  - `todayFortune`(옛 API)는 문구·행운 색 용으로 남아 있고 score = `dayScore`
  - 행운 색·숫자·방향 = 사주에서 가장 부족한 오행
  - 시간 보정: 서울 기준 −30분만(출생지·옛 서머타임 보정 없음)
- `lib/main.dart` — 화면 전부와 강아지 목록 `dogs`(이름·견종·이모지·말투 앞뒤 `prefix`/`suffix`)
  - `LivelyDog`: 숨쉬기·흔들기(속도 `beatMs`는 강아지 성격별), 통통 등장, 탭하면 점프+하트+진동. '동작 줄이기' 설정이면 멈춤
  - `SpeechBubble`(꼬리 말풍선, 한 글자씩 타이핑) · `DogTalk`(말풍선+강아지, 탭하면 다음 대사; 대사 목록 = 화면별 문구 + `Dog.taps`)
  - 표정: 운세 탭은 1.6초 think → 결과 공개(총운 78점↑ happy, 62점↓ sad = `goodScore`/`badScore`, 각각 1년 중 약 12%·8%). 도장 大吉/吉/小吉, 달력 빨간 칸도 같은 기준. 쓰다듬으면 1.5초 happy. 표정 그림이 없으면 기본 그림
  - 강아지 선택은 옆으로 넘기는 PageView, 배경이 강아지 색으로 바뀜
  - **온보딩(강아지 고르기·정보 입력) UI 는 바꾸지 않는다**(대표 결정). 폰 글자는 1.3배까지만 따라 커지고(`_FitText`), 강아지 고르기는 넘칠 때만 통째로 줄어든다
  - 내 사주 탭: **결과를 크게 먼저, 근거는 작게 아래**(대표 결정). "바다 같은 사람" → 많은·부족한 기운(그림 + 이름 크게 + 뜻 `elemMany`·`elemLack`) → 개수 → 여덟 글자. 시주·일주 같은 용어 대신 해·달·날·시간 + 입력한 생일(1995년). 오행은 어디서나 나무·불·흙·금·물(`elemKo`)로만 부른다
  - 탭은 한 번 열면 버리지 않는다(`IndexedStack`). 오늘 운세를 고민하는 장면은 앱을 켜고 처음 한 번만, 강아지·정보·날짜가 바뀌면 다시(`_seen`)
  - 행운 챙기기: 채울 기운(그림 + 이름 크게 + 행운 색)이 먼저, 음식·물건·숫자·방향·조심은 아래 줄 목록(대표가 시안 B 로 정함)
  - 끝까지 스크롤해도 늘어나거나 튕기지 않는다(`_FlatScroll`)
  - 정보 입력(`ProfilePage`) 배치: 강아지는 모든 단계에서 같은 자리·크기, 답하는 부분은 남은 공간 가운데, '다음'은 맨 아래 고정(키보드가 뜨면 그 위). 이름 단계만 키보드 높이만큼 강아지가 작아진다
  - `_FortuneBody`(도장 + 분야별 `_AreaRow` + 행운)를 오늘 탭과 `_PeriodPage` 가 같이 씀. 분야 아이콘은 `assets/icons/{money,love,work,health,people,luck}.png`, 오행 그림은 `{wood,fire,earth,metal,water}.png`(ChatGPT 로 기존 아이콘을 그림체 기준으로 첨부해 만듦, 192px 투명)
- `lib/motion.dart` — 모션 규칙(app-polish): `showAppSnack`(기본 SnackBar 대신, 아래에서 올라왔다 사라짐), `SpringPop`(아래 탭 아이콘), `LinearSpinner`(카드 만드는 중), 글자 애니메이션 `LineStagger`(탭 제목)·`WordRise`(운세 제목)·`BlurInText`(궁합 이름표)·`RollText`(달력의 달). 한 화면에 2개까지. '동작 줄이기'면 글자 애니메이션과 스프링은 멈춤
- `lib/evening.dart` — 밤 알림: 매일 **밤 11시 고정**(대표 결정) **다음 날** 운세. 제목은 강아지별 7개(`noteTitles`), 본문은 점수대별(`noteBodies`)을 날짜 순서로 돌려 쓴다. 늦으면 자정을 넘길 수 있어 본문에 "내일(24일)"처럼 날짜를 꼭 넣는다. 서버 없이 `flutter_local_notifications` 로 30일치를 하루씩 예약하고 앱을 열 때마다 다시 채운다. 누르면 내일 운세 화면. 안드로이드는 최대 1시간쯤 늦게 뜰 수 있어 화면에 "11시쯤"으로 적는다. 켜고 끄기는 오늘 탭 맨 아래, 기본은 꺼짐. 잠금 화면에 뜨므로 이름은 넣지 않는다. 테스트는 `eveningNotifier` 를 가짜로 바꾼다(`test/evening_test.dart`)
- `test/dog_talk_test.dart` — 강아지 탭 → 대사 넘김, 점수별 표정
- `test/profile_picker_test.dart` — 대화형 입력: 이름 → 성별 → 생일 휠 → 시간 휠 → 확인 후 저장
- `test/home_back_test.dart` — 뒤로 가기, 운세 모음(이번 달·분야별·달력·궁합) 화면이 열림
- `test/fortune_rules_test.dart` — 풀이가 명리 규칙대로 맞는지: 간지(율리우스일·오호둔·연도식과 대조), 십신·오행·합충·도화 표, 분야별 규칙(재물=재성, 애정=여 관성·남 재성, 직장=관성·인성, 대인=비겁, 건강=부족 오행), 합 +10·충 −12·도화 +12 정확값, 문구-점수 모순 없음, 행운 오행 대응, 궁합 점수표, 1년 분포
- `test/share_test.dart` — 오늘·궁합 카드 화면이 열리고, 이름 끄기·생일 미포함
- `test/saju_test.dart` — 사주 계산 검증(2000-01-01 12:00 = 기묘·병자·무오·무오)
- `test/line_break_test.dart` — 실제 글꼴로 모든 화면을 폭 320·360·411, 글자 1배·1.3배·2배로 그려 단어 중간 줄바꿈과 화면 넘침을 찾는다

## 디자인 (aura-farming 적용)
- 그림: 신문 연재만화 같은 손그림 검은 펜 선화 + 견종 털색 한 가지 연한 단색(그라데이션·광택 없음). 특정 만화 캐릭터를 흉내 내지 않는다. 새 그림은 기존 그림을 '그림체 기준'으로 첨부해 ChatGPT에 요청
- 방향: 한지 운세지 + 인주 도장. 색은 한지 `_paper`·먹 `_ink`(보조 `_inkSoft`)·인주 `_seal` 셋. 오행 색은 데이터 표시용으로만.
- 글꼴 둘: 고운바탕 굵게(`_serif`, 제목·숫자) / 고운돋움(본문). 한자는 `HanjaSerif`(Noto Serif KR에서 뽑은 30여 자)로 대신 나옴.
- 글꼴은 줄여서 넣었다. lib 에 새 한자·드문 글자를 쓰면 `tool/subset_fonts.sh`(fonttools 필요)를 다시 돌린다.
- 금지: 이모지 장식, 그림자 카드 나열, 보라 그라데이션. 단락은 카드 대신 먹선(`_Section`). 간격 4의 배수, 모서리 4.
- 시그니처: 오늘 점수 = 붉은 도장(`_Seal`, 大吉/吉/小吉)이 쿵 찍힘.
- 아래 탭: 일반 NavigationBar(아이콘+글자). 알약 표시 없이 고른 탭만 먹색·채운 아이콘, 나머지 연한 색, 위에 먹선. 대표가 일반 탭바로 정함.

## 검증
- `flutter analyze`, `flutter test`, `flutter build ios --simulator --debug`, `flutter build apk --debug`
- 시연 영상: `integration_test/demo_test.dart` 가 시뮬레이터에서 실제로 화면을 눌러 가며 전체 흐름을 돈다(약 90초). `xcrun simctl io <기기> recordVideo --codec=h264 파일 &` 로 녹화를 켜고 `flutter test integration_test/demo_test.dart -d <기기>` 를 돌린 뒤, 녹화 프로세스를 `kill -INT` 하고 `wait` 로 끝날 때까지 기다린다(안 기다리면 파일이 깨진다).
- 폴더명은 영어로 유지(한글 경로면 `flutter analyze` 가 죽는다).
- 시뮬레이터에서 입력을 건너뛰려면 앱을 지우고 다시 설치한 뒤, 첫 실행 전에 앱 컨테이너의 `Library/Preferences/com.unsewatdaeng.app.plist` 에 `flutter.dog`(int), `flutter.profile`(JSON 문자열)을 python plistlib 로 써넣는다(실행 중에 쓰면 설정 캐시 때문에 무시됨, `simctl spawn defaults` 는 다른 곳에 써서 안 됨).

## 개인정보 처리방침
- `docs/privacy/index.html`(한·영) → GitHub Pages `https://alsdud110.github.io/unse_watdaeng/privacy/` (main, /docs)
- 앱 '내 사주' 탭 맨 아래 링크(`privacyUrl`, `lib/store_links.dart`). 스토어 등록에도 같은 주소.
- 광고·분석·서버를 넣거나 저장·공유하는 정보가 바뀌면 방침과 시행일을 먼저 고친다.

## 규칙
- 앱의 핵심은 귀여움. 강아지는 그림만 띄우지 말고 항상 움직이고 반응하게(사주 풀이 앱은 이미 많음).
- 대표에게 보이는 글은 한국어.
- 화면은 세로 고정, iOS 는 iPhone 전용(iPad 미지원)
- 한 줄이어야 하는 제목은 `FitLine`(폭이 모자라면 글자를 줄임). 말투는 해요체, "~할 수 있어요·도움이 돼요" 같은 설명조와 빈말은 쓰지 않는다.
- 두 줄이 될 수 있는 문장은 `Text` 대신 `FlowText`(`lib/line_break.dart`, 띄어쓰기에서만 줄바꿈). 테스트에서 그 글을 찾을 땐 U+2060 을 빼고 비교한다.
- 운세 문구는 다정하고 가볍게. 화면 하단에 "재미로 보는 운세" 안내는 유지.
- 풀이 규칙을 바꾸면 `test/saju_test.dart` 도 같이 고친다.

## 남은 일
- (완료) 강아지 손그림 5종 × 표정 4개 → `assets/dogs/<강아지>.png`, `<강아지>_{happy,sad,think}.png` (512px, 투명 배경) + 분야 아이콘 6개
- (완료) 앱 아이콘·스플래시: `tool/brand.py` 로 만든다. 아이콘 = 한지색 + 감자 얼굴(귀가 iOS 둥근 모서리에 안 잘리게 82%), 안드로이드 적응형 = 앉은 감자 전신(`mipmap-anydpi-v26`), 스플래시 = 감자 + "운세왔댕" + 吉 도장 + 한 줄(iOS LaunchImage 240×340pt, Android `splash_dog`), 배경은 앱과 같은 `#FBF5EA`, Android 12+ 도 `values-v31` 에서 같은 색. 시뮬레이터는 옛 스플래시 스냅샷을 기억하므로 확인할 땐 재부팅
- 확장 후보: 대운(10년 운), 출생지 경도 보정, 광고(보상형 '간식 주기' 추천)
- 출시: 스토어 등록(`release-app` 스킬)
- 출시 직후: `lib/store_links.dart` 에 App Store·Play 링크 붙여 넣기 → `flutter test` → 새 빌드 제출(공유 글에 설치 링크가 들어감)
