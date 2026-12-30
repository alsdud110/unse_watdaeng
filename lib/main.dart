import 'dart:async';
import 'dart:convert';

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ads.dart';
import 'birth_wheel.dart';
import 'evening.dart';
import 'line_break.dart';
import 'motion.dart';
import 'saju.dart';
import 'store_links.dart';

void main() => runApp(const UnseWatdaengApp());

class Dog {
  final String name, breed, image, intro, prefix, suffix;
  final Color color;
  final int beatMs; // 숨쉬기 한 박자 길이. 성격마다 다름(감자·몽실 빠름, 백구 느림)
  final List<String> taps; // 쓰다듬었을 때 대사
  const Dog(
    this.name,
    this.breed,
    this.image,
    this.color,
    this.intro,
    this.prefix,
    this.suffix,
    this.beatMs,
    this.taps,
  );
  // 말버릇("멍.")만 다음 줄에 혼자 남지 않게 줄바꿈 없는 공백으로 붙인다
  String say(String text) => '$prefix$text\u00A0$suffix';
}

const dogs = [
  Dog(
    '콩이',
    '시바견',
    'kongi',
    Color(0xFFF6C38B),
    '돌려 말 안 해. 팩트로 봐줄게.',
    '흠, ',
    '멍.',
    1400,
    ['…쓰다듬는 건 허락해 줄게.', '흠, 간식은 운세 다 보고 줘.'],
  ),
  Dog(
    '몽실',
    '포메라니안',
    'mongsil',
    Color(0xFFFFE08A),
    '오늘도 너 최고야! 신나게 봐줄게!',
    '와앙! ',
    '멍멍!',
    600,
    ['헤헤 간지러워! 더 해줘!', '너 오늘 진짜 귀엽다! 멍멍!'],
  ),
  Dog(
    '백구 할배',
    '진돗개 도사',
    'baekgu',
    Color(0xFFE4E7EC),
    '허허, 육십갑자를 다 돌아본 몸이니라.',
    '허허, ',
    '…왈.',
    1800,
    ['허허, 늙은 몸을 그리 쓰다듬으면… 좋구나.', '서두르지 말거라. 복은 천천히 오느니라.'],
  ),
  Dog(
    '초코',
    '푸들 점성술사',
    'choco',
    Color(0xFFD9B8A3),
    '별과 간지를 읽는 우아한 푸들이에요~',
    '음~ ',
    '멍♡',
    1100,
    ['어머, 수정구슬은 만지면 안 돼요~♡', '별들이 당신 보고 웃고 있어요~'],
  ),
  Dog(
    '감자',
    '웰시코기',
    'gamja',
    Color(0xFFFFC9B5),
    '짧은 다리로 열심히 뛰어서 운세 물어왔어!',
    '헥헥, ',
    '멍!',
    500,
    ['헥헥! 나 방금 막 달려왔어!', '엉덩이 만졌지? 다 알아 멍!'],
  ),
];

// 디자인: 한지 운세지 + 인주 도장. 글꼴 둘(고운바탕 = 제목·숫자, 고운돋움 = 본문),
// 색 셋(한지 · 먹 · 인주). 간격은 4의 배수, 모서리는 종이처럼 4.
const _paper = Color(0xFFFBF5EA);
const _bubble = Color(0xFFFFFDF8);
const _ink = Color(0xFF33261D);
const _inkSoft = Color(0xFF75655A);
const _seal = Color(0xFFC23B26);
const _rule = Color(0x2E33261D);
const _display = 'GowunBatang';
const _hanja = ['HanjaSerif']; // 고운 글꼴엔 한자가 없음(tool/subset_fonts.sh)
const _corner = BorderRadius.all(Radius.circular(4));
TextStyle _serif(double size, {Color color = _ink}) => TextStyle(
  fontFamily: _display,
  fontFamilyFallback: _hanja,
  fontWeight: FontWeight.w700,
  fontSize: size,
  color: color,
  height: 1.3,
);
const _soft = TextStyle(fontSize: 14, color: _inkSoft);

const _elemColors = [
  Color(0xFF6BBF59),
  Color(0xFFE8604C),
  Color(0xFFE0B341),
  Color(0xFFB0B7C3),
  Color(0xFF4A78C2),
];

/// 끝까지 스크롤해도 화면이 늘어나거나 튕기지 않게 한다(대표 결정).
class _FlatScroll extends MaterialScrollBehavior {
  const _FlatScroll();
  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}

class UnseWatdaengApp extends StatelessWidget {
  const UnseWatdaengApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '운세왔댕 - 강아지가 봐주는 오늘의 운세',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ko'),
    supportedLocales: const [Locale('ko')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    scrollBehavior: const _FlatScroll(),
    theme: ThemeData(
      fontFamily: 'GowunDodum',
      fontFamilyFallback: _hanja,
      scaffoldBackgroundColor: _paper,
      colorScheme: ColorScheme.fromSeed(seedColor: _seal).copyWith(
        primary: _ink,
        onPrimary: _paper,
        secondary: _seal,
        surface: _paper,
        onSurface: _ink,
        outline: _rule,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _paper,
        surfaceTintColor: Colors.transparent,
        foregroundColor: _ink,
        titleTextStyle: _serif(20),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: _ink,
        unselectedLabelColor: _inkSoft,
        indicatorColor: _seal,
        dividerColor: _rule,
        labelStyle: _serif(16),
        unselectedLabelStyle: _serif(16),
      ),
      dividerTheme: const DividerThemeData(
        color: _rule,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _ink,
          foregroundColor: _paper,
          minimumSize: const Size.fromHeight(52),
          shape: const RoundedRectangleBorder(borderRadius: _corner),
          textStyle: const TextStyle(fontFamily: 'GowunDodum', fontSize: 16),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: _ink,
          selectedForegroundColor: _paper,
          foregroundColor: _ink,
          side: const BorderSide(color: _ink),
          shape: const RoundedRectangleBorder(borderRadius: _corner),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: _rule),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: _ink, width: 2),
        ),
        // 입력한 글자와 헷갈리지 않게 연하게
        hintStyle: _serif(24, color: _inkSoft.withValues(alpha: 0.45)),
        labelStyle: const TextStyle(color: _inkSoft),
        floatingLabelStyle: const TextStyle(color: _ink),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? _ink : null,
        ),
        side: const BorderSide(color: _ink, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? _paper : _inkSoft,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? _seal : _paper,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? _seal : _inkSoft,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: _paper),
      // 알약 표시 없이 색으로만 고른 탭 표시
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: _paper,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: 'GowunDodum',
            fontSize: 12,
            color: s.contains(WidgetState.selected) ? _ink : _inkSoft,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected)
                ? _ink
                : _inkSoft.withValues(alpha: 0.7),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _seal,
          textStyle: _serif(16),
        ),
      ),
    ),
    home: const Home(),
  );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  SharedPreferences? prefs;
  int? dog;
  Profile? profile;
  bool nightNote = false; // 밤 11시 내일 운세 알림
  Object? _seen; // 오늘 결과를 이미 본 (날짜, 강아지, 정보). 같으면 다시 고민하지 않는다
  DateTime? _openedDay; // 알림으로 열어 둔 운세 날짜
  // 바꾸는 중이어도 기존 값은 지우지 않는다 → 뒤로 가면 그대로
  bool pickingDog = false, editing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    eveningNotifier.onOpen = _openDay;
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    eveningNotifier.onOpen = null;
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _petted = p.getBool('petted') ?? false;
    if (!mounted) return;
    setState(() {
      prefs = p;
      dog = p.getInt('dog');
      final j = p.getString('profile');
      profile = j == null ? null : Profile.fromJson(jsonDecode(j));
      nightNote = p.getBool('nightNote') ?? false;
    });
    if (!nightNote) return;
    _syncEvening();
    final day = await eveningNotifier.launchedFrom();
    if (day != null) _openDay(day);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    setState(() {}); // 자정을 넘겨 돌아왔으면 오늘 운세를 새로 그린다
    // 30일치만 예약되므로 앱을 볼 때마다 다시 채운다
    if (nightNote) _syncEvening();
  }

  void _syncEvening() {
    final (d, p) = (dog, profile);
    eveningNotifier.schedule(
      !nightNote || d == null || p == null
          ? const []
          : eveningNotes(dogs[d], p, DateTime.now()),
    );
  }

  Future<void> setNightNote(bool on) async {
    if (on) {
      final ok = await eveningNotifier.requestPermission();
      if (!mounted) return;
      if (!ok) {
        showAppSnack(context, '알림이 꺼져 있어요. 휴대폰 설정에서 운세왔댕 알림을 켜 주세요');
        return;
      }
    }
    prefs!.setBool('nightNote', on);
    setState(() => nightNote = on);
    _syncEvening();
    final from = DateTime.now().hour >= noteHour ? '내일' : '오늘';
    showAppSnack(context, on ? '$from 밤부터 알려 줄게요' : '알림을 껐어요');
  }

  /// 알림을 누르면 그날 운세. 다음 날 늦게 눌렀으면 오늘 탭이 곧 그 운세다.
  void _openDay(DateTime day) {
    final (d, p) = (dog, profile);
    if (!mounted || d == null || p == null) return;
    if (!day.isAfter(DateTime.now())) return;
    // 꺼진 앱을 알림으로 켜면 launchedFrom 과 onOpen 이 둘 다 올 수 있다
    if (_openedDay == day) return;
    _openedDay = day;
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => _dayPage(dogs[d], p, day, title: '내일 운세'),
          ),
        )
        .then((_) => _openedDay = null);
  }

  void pickDog(int i) {
    prefs!.setInt('dog', i);
    setState(() {
      dog = i;
      pickingDog = false;
    });
    if (nightNote) _syncEvening();
  }

  void saveProfile(Profile p) {
    prefs!.setString('profile', jsonEncode(p.toJson()));
    setState(() {
      profile = p;
      editing = false;
    });
    if (nightNote) _syncEvening();
  }

  @override
  Widget build(BuildContext context) {
    if (prefs == null) return const Scaffold();
    final Widget page;
    VoidCallback? back;
    if (dog == null || pickingDog) {
      back = dog == null ? null : _closeDogs;
      page = DogSelectPage(
        key: const ValueKey('dog'),
        initial: dog,
        onPick: pickDog,
        onBack: back,
      );
    } else if (profile == null || editing) {
      back = _closeProfile;
      page = ProfilePage(
        key: const ValueKey('profile'),
        dog: dogs[dog!],
        initial: profile,
        onSave: saveProfile,
        onBack: back,
      );
    } else {
      final now = (DateUtils.dateOnly(DateTime.now()), dog, profile);
      page = FortunePage(
        key: ValueKey(now.$1),
        seen: _seen == now,
        onSeen: () => _seen = now,
        dog: dogs[dog!],
        profile: profile!,
        onChangeDog: () => setState(() => pickingDog = true),
        onEditProfile: () => setState(() => editing = true),
        nightNote: nightNote,
        onNightNote: setNightNote,
      );
    }
    // 안드로이드 뒤로 버튼도 앱을 끄지 않고 이전 화면으로
    return PopScope(
      canPop: back == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back?.call();
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: page,
      ),
    );
  }

  void _closeDogs() => setState(() => pickingDog = false);

  // 처음 입력 중이면 강아지 고르기로, 수정 중이면 운세로
  void _closeProfile() =>
      setState(() => profile == null ? pickingDog = true : editing = false);
}

/// 살아 있는 강아지: 숨쉬기·흔들기(성격별 속도), 통통 등장, 누르면 점프 + 하트.
class LivelyDog extends StatefulWidget {
  final Dog dog;
  final double size;
  final String?
  mood; // null(기본) · happy · sad · think · 분야 이름(money 등) · hanbok
  final VoidCallback? onTap;
  const LivelyDog(
    this.dog, {
    super.key,
    this.size = 200,
    this.mood,
    this.onTap,
  });
  @override
  State<LivelyDog> createState() => _LivelyDogState();
}

class _LivelyDogState extends State<LivelyDog> with TickerProviderStateMixin {
  late final idle = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.dog.beatMs),
  );
  late final hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  late final enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  final _rand = Random();
  double _heartX = 0;
  Timer? _pet; // 쓰다듬는 중이면 잠깐 happy 표정

  String _path(String? mood) => _dogAsset(widget.dog, mood);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // '동작 줄이기' 설정이면 가만히 있게
    if (MediaQuery.disableAnimationsOf(context)) {
      idle.stop();
      enter.value = 1;
    } else if (!idle.isAnimating) {
      idle.repeat(reverse: true);
    }
    for (final m in {null, 'happy', 'sad', 'think', widget.mood}) {
      precacheImage(AssetImage(_path(m)), context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _pet?.cancel();
    idle.dispose();
    hop.dispose();
    enter.dispose();
    super.dispose();
  }

  void _tap() {
    HapticFeedback.lightImpact();
    _heartX = _rand.nextDouble() * 0.5 - 0.25;
    hop.forward(from: 0);
    _pet?.cancel();
    setState(
      () => _pet = Timer(
        const Duration(milliseconds: 1500),
        () => setState(() => _pet = null),
      ),
    );
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final path = _path(
      _pet != null && widget.mood != 'think' ? 'happy' : widget.mood,
    );
    final image = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(a),
          child: c,
        ),
      ),
      child: Image.asset(
        path,
        key: ValueKey(path),
        width: s,
        height: s,
        gaplessPlayback: true,
        semanticLabel: '${widget.dog.name} (${widget.dog.breed})',
        // 표정 그림이 없으면 기본 그림
        errorBuilder: (_, _, _) =>
            Image.asset(_path(null), width: s, height: s),
      ),
    );
    return Semantics(
      button: true,
      label: '${widget.dog.name} 쓰다듬기',
      child: GestureDetector(
        onTap: _tap,
        child: SizedBox(
          width: s,
          height: s * 1.15,
          child: AnimatedBuilder(
            animation: Listenable.merge([idle, hop, enter]),
            child: image,
            builder: (context, child) {
              final b = Curves.easeInOut.transform(idle.value);
              final h = hop.value;
              final air = sin(h * pi); // 0 → 1(꼭대기) → 0
              final pop = Curves.elasticOut.transform(enter.value);
              return Stack(
                alignment: Alignment.bottomCenter,
                clipBehavior: Clip.none,
                children: [
                  // 바닥 그림자: 뛰면 작아짐
                  Container(
                    width: s * 0.62 * (1 - 0.35 * air) * pop,
                    height: s * 0.07,
                    margin: EdgeInsets.only(bottom: s * 0.02),
                    decoration: BoxDecoration(
                      color: _ink.withValues(alpha: 0.10 * (1 - 0.5 * air)),
                      borderRadius: BorderRadius.all(
                        Radius.elliptical(s, s * 0.07),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: s * 0.05 + air * s * 0.16,
                    child: Transform.rotate(
                      angle: (b - 0.5) * 0.06,
                      alignment: Alignment.bottomCenter,
                      child: Transform.scale(
                        alignment: Alignment.bottomCenter,
                        scaleX: pop * (1 - 0.02 * b - 0.05 * air),
                        scaleY: pop * (1 + 0.03 * b + 0.07 * air),
                        child: child,
                      ),
                    ),
                  ),
                  if (hop.isAnimating)
                    Positioned(
                      top: s * (0.05 - 0.25 * h),
                      left: s * (0.45 + _heartX),
                      child: Opacity(
                        opacity: 1 - h,
                        child: Transform.scale(
                          scale: 0.6 + h,
                          child: Icon(
                            Icons.favorite,
                            color: _seal,
                            size: s * 0.12,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 꼬리 달린 말풍선. 글자가 한 글자씩 나온다(자리는 미리 잡아서 흔들리지 않음).
class SpeechBubble extends StatefulWidget {
  final String text;
  const SpeechBubble(this.text, {super.key});
  @override
  State<SpeechBubble> createState() => _SpeechBubbleState();
}

class _SpeechBubbleState extends State<SpeechBubble>
    with SingleTickerProviderStateMixin {
  late final type = AnimationController(vsync: this);

  void _start() {
    type.duration = Duration(milliseconds: 30 * widget.text.length);
    if (MediaQuery.disableAnimationsOf(context)) {
      type.value = 1;
    } else {
      type.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (type.value == 0) _start();
  }

  @override
  void didUpdateWidget(SpeechBubble old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _start();
  }

  @override
  void dispose() {
    type.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 16, height: 1.5, color: _ink);
    final text = widget.text.keepAll;
    return TweenAnimationBuilder<double>(
      key: ValueKey(widget.text),
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.elasticOut,
      builder: (context, v, child) => Transform.scale(
        scale: v,
        alignment: Alignment.bottomCenter,
        child: child,
      ),
      child: _Bubble(
        AnimatedBuilder(
          animation: type,
          builder: (context, _) {
            final n = (text.length * type.value).round();
            return Text.rich(
              TextSpan(
                style: style,
                children: [
                  TextSpan(text: text.substring(0, n)),
                  TextSpan(
                    text: text.substring(n),
                    style: const TextStyle(color: Colors.transparent),
                  ),
                ],
              ),
              semanticsLabel: widget.text,
              textWidthBasis: TextWidthBasis.longestLine,
            );
          },
        ),
      ),
    );
  }
}

/// 말풍선 겉모양(테두리 + 꼬리)
class _Bubble extends StatelessWidget {
  final Widget child;
  const _Bubble(this.child);

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _bubble,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _ink, width: 1.2),
        ),
        child: child,
      ),
      // 꼬리를 테두리 위로 겹쳐 선이 끊기지 않게
      Transform.translate(
        offset: const Offset(0, -1.2),
        child: CustomPaint(size: const Size(20, 12), painter: _TailPainter()),
      ),
    ],
  );
}

class _TailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final v = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);
    canvas.drawPath(Path.from(v)..close(), Paint()..color = _bubble);
    canvas.drawPath(
      v,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}

/// 말풍선 + 강아지. 강아지를 누르면 다음 대사로 넘어간다.
class DogTalk extends StatefulWidget {
  final Dog dog;
  final List<String> lines;
  final double size;
  final String? mood;
  final bool keepHint; // 온보딩은 안내를 늘 보여 준다
  const DogTalk({
    super.key,
    required this.dog,
    required this.lines,
    this.size = 200,
    this.mood,
    this.keepHint = false,
  });
  @override
  State<DogTalk> createState() => _DogTalkState();
}

/// 강아지를 한 번이라도 눌러 봤으면 안내를 더 보여 주지 않는다
bool _petted = false;

class _DogTalkState extends State<DogTalk> {
  int i = 0;
  late final bool hint = widget.keepHint || !_petted;

  void _tap() {
    setState(() => i++);
    if (_petted) return;
    _petted = true;
    SharedPreferences.getInstance().then((p) => p.setBool('petted', true));
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      // 말풍선이 위로 자라게 해서 대사 길이가 달라도 강아지가 덜 흔들리게
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 96),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: SpeechBubble(widget.lines[i % widget.lines.length]),
        ),
      ),
      LivelyDog(widget.dog, size: widget.size, mood: widget.mood, onTap: _tap),
      if (hint)
        // 누른 화면에서는 자리를 남겨 아래 내용이 튀지 않게
        Opacity(
          opacity: widget.keepHint || !_petted ? 1 : 0,
          child: const FlowText(
            '강아지를 톡 눌러보세요',
            style: TextStyle(fontSize: 12, color: _inkSoft),
          ),
        ),
    ],
  );
}

class DogSelectPage extends StatefulWidget {
  final ValueChanged<int> onPick;
  final int? initial;
  final VoidCallback? onBack;
  const DogSelectPage({
    super.key,
    required this.onPick,
    this.initial,
    this.onBack,
  });
  @override
  State<DogSelectPage> createState() => _DogSelectPageState();
}

class _DogSelectPageState extends State<DogSelectPage> {
  late int page = widget.initial ?? 0;
  late final pager = PageController(viewportFraction: 0.86, initialPage: page);

  @override
  void dispose() {
    pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dogSize = min(230.0, MediaQuery.sizeOf(context).height * 0.27);
    return _FitText(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        color: Color.alphaBlend(
          dogs[page].color.withValues(alpha: 0.25),
          _paper,
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    widget.onBack == null ? 24 : 0,
                    24,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.onBack != null)
                        Transform.translate(
                          offset: const Offset(-12, 0),
                          child: IconButton(
                            tooltip: '뒤로',
                            icon: const Icon(
                              Icons.arrow_back_ios_new,
                              size: 20,
                            ),
                            onPressed: widget.onBack,
                          ),
                        ),
                      Text('운세왔댕', style: _serif(40)),
                      const SizedBox(height: 4),
                      const FlowText(
                        '오늘은 누구한테 사주를 볼까요?',
                        style: TextStyle(fontSize: 16, color: _inkSoft),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: pager,
                    itemCount: dogs.length,
                    onPageChanged: (p) {
                      HapticFeedback.selectionClick();
                      setState(() => page = p);
                    },
                    itemBuilder: (context, i) {
                      final d = dogs[i];
                      return AnimatedScale(
                        scale: i == page ? 1 : 0.86,
                        duration: const Duration(milliseconds: 300),
                        child: // 짧은 화면이나 큰 글자에서 넘칠 때만 통째로 줄어든다
                        LayoutBuilder(
                          builder: (context, box) => FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: box.maxWidth,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  DogTalk(
                                    dog: d,
                                    lines: [d.intro, ...d.taps],
                                    size: dogSize,
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(d.name, style: _serif(28)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: FlowText(d.breed, style: _soft),
                                      ),
                                      Text(
                                        '${i + 1} / ${dogs.length}',
                                        style: _serif(14, color: _inkSoft),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton(
                                    onPressed: i == page
                                        ? () => widget.onPick(i)
                                        : null,
                                    child: Text('${d.name}한테 볼래요'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Row(
                    children: [
                      for (var i = 0; i < dogs.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.only(right: 4),
                          width: i == page ? 24 : 8,
                          height: 2,
                          color: i == page ? _ink : _rule,
                        ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: FlowText(
                          '옆으로 넘겨서 다른 친구도 만나보세요',
                          style: TextStyle(fontSize: 12, color: _inkSoft),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 정보 입력: 강아지가 한 화면에 하나씩 묻는 대화형.
class ProfilePage extends StatefulWidget {
  final Dog dog;
  final ValueChanged<Profile> onSave;
  final Profile? initial; // 수정이면 기존 값을 채워 둔다
  final VoidCallback? onBack;
  const ProfilePage({
    super.key,
    required this.dog,
    required this.onSave,
    this.initial,
    this.onBack,
  });
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final p = widget.initial;
  late final name = TextEditingController(text: p?.name);
  late bool male = p?.male ?? false, timeKnown = p?.timeKnown ?? true;
  bool lunar = false, leap = false; // 저장은 양력으로만 해서 수정 땐 양력으로 보여 준다
  late Ymd date = p == null
      ? (1995, 1, 1)
      : (p!.birth.year, p!.birth.month, p!.birth.day);
  late DateTime time = p != null && p!.timeKnown
      ? p!.birth
      : DateTime(2000, 1, 1, 12);
  int step = 0; // 0 이름 · 1 성별 · 2 생일 · 3 시간 · 4 확인

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  String get _n => name.text.trim();
  String get _dateLabel =>
      '${lunar ? '음력 ' : ''}${date.$1}년 ${date.$2}월 ${date.$3}일${lunar && leap ? '(윤달)' : ''}';

  // 아래에 고정된 다음 버튼을 가리지 않게 그 위에 띄운다
  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: FlowText(m),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 88),
    ),
  );

  void _next() {
    if (step == 0 && _n.isEmpty) return _snack('이름(별명)을 알려주세요');
    if (step == 2) {
      final error = birthError(date, lunar: lunar, leap: leap);
      if (error != null) return _snack(error);
    }
    FocusScope.of(context).unfocus();
    setState(() => step++);
  }

  void _back() => step == 0 ? widget.onBack?.call() : setState(() => step--);

  void _submit() {
    final d = birthOf(date, lunar: lunar, leap: leap)!;
    widget.onSave(
      Profile(
        _n,
        male,
        d.copyWith(hour: time.hour, minute: time.minute),
        timeKnown,
      ),
    );
  }

  String get _question => switch (step) {
    0 => '이름이 뭐예요? 별명도 좋아요.',
    1 => '$_n, 반가워요! 성별은요?',
    2 => '생일은 언제예요?',
    3 => '몇 시에 태어났어요? 몰라도 괜찮아요.',
    _ =>
      '$_dateLabel${timeKnown ? ' ${TimeOfDay.fromDateTime(time).format(context)}' : ''}에 태어난 $_n, 맞아요?',
  };

  // 아이폰 알림 설정처럼 화면 안에서 돌리는 휠
  Widget _timeWheel() => SizedBox(
    height: 200,
    child: CupertinoDatePicker(
      mode: CupertinoDatePickerMode.time,
      initialDateTime: time,
      onDateTimeChanged: (t) => time = t,
    ),
  );

  List<Widget> _answer() => switch (step) {
    0 => [
      TextField(
        controller: name,
        autofocus: p == null,
        textAlign: TextAlign.center,
        style: _serif(24),
        decoration: const InputDecoration(hintText: '이름 또는 별명'),
        onSubmitted: (_) => _next(),
      ),
    ],
    1 => [
      Row(
        children: [
          for (final (m, label) in [(false, '여자'), (true, '남자')])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _Choice(
                  label,
                  selected: p != null && male == m,
                  onTap: () {
                    male = m;
                    _next();
                  },
                ),
              ),
            ),
        ],
      ),
    ],
    2 => [
      SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: false, label: Text('양력')),
          ButtonSegment(value: true, label: Text('음력')),
        ],
        selected: {lunar},
        onSelectionChanged: (s) => setState(() {
          lunar = s.first;
          date = switchCalendar(date, toLunar: lunar);
        }),
      ),
      if (lunar)
        CheckboxListTile(
          value: leap,
          onChanged: (v) => setState(() => leap = v!),
          title: const Text('윤달이에요'),
          contentPadding: EdgeInsets.zero,
        ),
      SizedBox(
        height: 200,
        child: BirthWheel(
          lunar: lunar,
          leap: leap,
          value: date,
          onChanged: (d) => setState(() => date = d),
        ),
      ),
    ],
    3 => [
      _timeWheel(),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () {
          timeKnown = false;
          _next();
        },
        child: const Text('시간은 몰라요'),
      ),
    ],
    _ => [
      Row(
        children: [
          Expanded(
            child: _Choice(
              '다시 쓸래요',
              selected: false,
              onTap: () => setState(() => step = 0),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _Choice('네, 맞아요', selected: true, onTap: _submit)),
        ],
      ),
    ],
  };

  @override
  Widget build(BuildContext context) => _FitText(
    child: Scaffold(
      appBar: AppBar(
        leading: step == 0 && widget.onBack == null
            ? null
            : IconButton(
                tooltip: '뒤로',
                icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                onPressed: _back,
              ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 5; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: i == step ? 16 : 6,
                height: 2,
                color: i <= step ? _ink : _rule,
              ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  // 강아지는 모든 단계에서 같은 자리·같은 크기.
                  // 이름 단계만 키보드가 올라오면 입력칸(말풍선까지 약 200)이 보이게 줄인다
                  final h = MediaQuery.sizeOf(context).height;
                  var size = (h * 0.22).clamp(130.0, 210.0), top = h * 0.03;
                  if (step == 0) {
                    final room = box.maxHeight - 200;
                    size = room.clamp(72.0, size);
                    top = (room - size).clamp(0.0, top);
                  }
                  return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(24, top, 24, 0),
                        sliver: SliverToBoxAdapter(
                          child: DogTalk(
                            key: ValueKey(step),
                            keepHint: true,
                            dog: widget.dog,
                            size: size,
                            mood: step == 4
                                ? 'happy'
                                : step >= 2
                                ? 'think'
                                : null,
                            lines: [
                              widget.dog.say(_question),
                              ...widget.dog.taps,
                            ],
                          ),
                        ),
                      ),
                      // 답하는 부분은 강아지와 아래 버튼 사이 가운데. 모자라면 스크롤
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _answer(),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (step == 0 || step == 2 || step == 3)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (step == 3) timeKnown = true;
                      _next();
                    },
                    child: const Text('다음'),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// 온보딩: 한 화면에 다 들어와야 해서 폰 글자를 아무리 키워도 1.3배까지만 커진다.
class _FitText extends StatelessWidget {
  final Widget child;
  const _FitText({required this.child});
  @override
  Widget build(BuildContext context) =>
      MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child);
}

/// 크게 누르는 선택 버튼
class _Choice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Choice(this.label, {required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => selected
      ? FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
        )
      : OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(64),
            foregroundColor: _ink,
            side: const BorderSide(color: _ink),
            shape: const RoundedRectangleBorder(borderRadius: _corner),
            textStyle: const TextStyle(fontFamily: 'GowunDodum', fontSize: 16),
          ),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
        );
}

String _areaIcon(Area a) => 'assets/icons/${a.name}.png';
String _elemIcon(int e) =>
    'assets/icons/${const ['wood', 'fire', 'earth', 'metal', 'water'][e]}.png';
const _luckIcon = 'assets/icons/luck.png';

/// 운세 화면: 아래 탭 셋(오늘 · 운세 모음 · 내 사주)
class FortunePage extends StatefulWidget {
  final Dog dog;
  final Profile profile;
  final VoidCallback onChangeDog, onEditProfile;
  final bool nightNote;
  final ValueChanged<bool> onNightNote;
  final bool seen; // 오늘 결과를 이미 봤으면 고민하는 장면을 건너뛴다
  final VoidCallback onSeen;
  const FortunePage({
    super.key,
    required this.dog,
    required this.profile,
    required this.onChangeDog,
    required this.onEditProfile,
    required this.nightNote,
    required this.onNightNote,
    required this.seen,
    required this.onSeen,
  });
  @override
  State<FortunePage> createState() => _FortunePageState();
}

class _FortunePageState extends State<FortunePage> {
  int tab = 0;
  final opened = {0}; // 한 번 연 탭은 버리지 않고 남겨 둔다(보던 자리 그대로)
  void pick(int i) {
    HapticFeedback.selectionClick();
    opened.add(i);
    setState(() => tab = i);
  }

  Widget _tabIcon(int i, IconData icon) =>
      SpringPop(active: tab == i, child: Icon(icon));

  @override
  Widget build(BuildContext context) {
    final (dog, profile) = (widget.dog, widget.profile);
    final saju = Saju.of(profile);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: Text(const ['운세왔댕', '운세 모음', '내 사주'][tab]),
        actions: [
          if (tab == 0)
            IconButton(
              tooltip: '운세 카드 공유',
              icon: const Icon(Icons.ios_share),
              onPressed: () => openTodayShare(context, dog, profile, saju, now),
            ),
          IconButton(
            tooltip: '강아지 바꾸기',
            icon: const Icon(Icons.pets),
            onPressed: widget.onChangeDog,
          ),
          IconButton(
            tooltip: '내 정보 수정',
            icon: const Icon(Icons.edit_outlined),
            onPressed: widget.onEditProfile,
          ),
        ],
      ),
      body: IndexedStack(
        index: tab,
        children: [
          for (var i = 0; i < 3; i++)
            if (!opened.contains(i))
              const SizedBox()
            else
              TickerMode(
                enabled: i == tab,
                child: switch (i) {
                  0 => _TodayTab(
                    dog: dog,
                    profile: profile,
                    saju: saju,
                    now: now,
                    nightNote: widget.nightNote,
                    onNightNote: widget.onNightNote,
                    seen: widget.seen,
                    onSeen: widget.onSeen,
                  ),
                  1 => _MoreTab(
                    dog: dog,
                    profile: profile,
                    saju: saju,
                    now: now,
                  ),
                  _ => _SajuTab(dog: dog, profile: profile, saju: saju),
                },
              ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BottomBanner(), // 세 탭이 같이 쓰는 배너, 늘 같은 자리
          NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: pick,
            destinations: [
              NavigationDestination(
                icon: _tabIcon(0, Icons.wb_sunny_outlined),
                selectedIcon: _tabIcon(0, Icons.wb_sunny_rounded),
                label: '오늘',
              ),
              NavigationDestination(
                icon: _tabIcon(1, Icons.grid_view_outlined),
                selectedIcon: _tabIcon(1, Icons.grid_view_rounded),
                label: '운세 모음',
              ),
              NavigationDestination(
                icon: _tabIcon(2, Icons.person_outline_rounded),
                selectedIcon: _tabIcon(2, Icons.person_rounded),
                label: '내 사주',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 점수에 따른 강아지 표정
// 총운은 다섯 분야 평균이라 폭이 좁다(중앙 71, 상·하위 10% 78·63). 신남·시무룩이 각각 열흘에 하루쯤 나오게 맞춤
const goodScore = 78, badScore = 62;
String dayTier(int score) => score >= goodScore
    ? '운 좋은 날'
    : score > badScore
    ? '무난하고 좋은 날'
    : '살살 쉬어 가는 날';
String? moodFor(int score) => score >= goodScore
    ? 'happy'
    : score <= badScore
    ? 'sad'
    : null;

/// 오늘 탭: 강아지가 잠깐 고민(think)하다가 결과를 공개한다.
class _TodayTab extends StatefulWidget {
  final Dog dog;
  final Profile profile;
  final Saju saju;
  final DateTime now;
  final bool nightNote;
  final ValueChanged<bool> onNightNote;
  final bool seen;
  final VoidCallback onSeen;
  const _TodayTab({
    required this.dog,
    required this.profile,
    required this.saju,
    required this.now,
    required this.nightNote,
    required this.onNightNote,
    required this.seen,
    required this.onSeen,
  });
  @override
  State<_TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<_TodayTab> {
  late bool thinking = !widget.seen;
  Timer? reveal;

  @override
  void initState() {
    super.initState();
    if (!thinking) return;
    reveal = Timer(const Duration(milliseconds: 1600), () {
      HapticFeedback.mediumImpact();
      widget.onSeen();
      setState(() => thinking = false);
    });
  }

  @override
  void dispose() {
    reveal?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (dog, profile, saju, now) = (
      widget.dog,
      widget.profile,
      widget.saju,
      widget.now,
    );
    final f = todayFortune(saju, now, profile.male);
    final pf = dayFortune(saju, profile.male, now);
    final best = pf.areas.reduce((a, b) => a.score >= b.score ? a : b);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
      children: [
        // key 가 바뀌면 강아지가 통통 다시 등장 = 결과 공개 연출
        DogTalk(
          key: ValueKey(thinking),
          dog: dog,
          size: 190,
          mood: thinking ? 'think' : moodFor(pf.total),
          lines: thinking
              ? [dog.say('음… 오늘 사주 펼쳐보는 중…')]
              : [
                  dog.say(
                    '${profile.name}, ${now.month}월 ${now.day}일 운세 봐왔어요.',
                  ),
                  dog.say(f.general),
                  dog.say('오늘은 ${best.area.ko}운이 제일 좋아요. ${best.summary}'),
                  dog.say(f.advice),
                  ...dog.taps,
                ],
        ),
        const SizedBox(height: 24),
        AnimatedOpacity(
          opacity: thinking ? 0 : 1,
          duration: const Duration(milliseconds: 400),
          child: thinking
              ? const SizedBox(height: 300)
              : _FortuneBody(
                  pf,
                  headline: dayTier(pf.total),
                  caption: '${now.month}월 ${now.day}일',
                  intro: dog.say(f.general),
                  extraLucky: [('숫자', '${f.number}'), ('방향', f.direction)],
                  lucky: saju.luckyElem,
                ),
        ),
        if (!thinking) ...[
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => openTodayShare(context, dog, profile, saju, now),
            icon: const Icon(Icons.ios_share),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('${dog.name} 카드로 자랑하기'),
            ),
          ),
          _NightNoteSection(dog, widget.nightNote, widget.onNightNote),
          const _Footnote(),
        ],
      ],
    );
  }
}

/// 밤 알림 켜기: 매일 밤 11시에 강아지가 내일 운세를 알려 준다
class _NightNoteSection extends StatelessWidget {
  final Dog dog;
  final bool on;
  final ValueChanged<bool> onChanged;
  const _NightNoteSection(this.dog, this.on, this.onChanged);

  @override
  Widget build(BuildContext context) => _Section('내일 운세 알림', [
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      // 안드로이드는 정확한 시각 권한 없이는 최대 1시간쯤 늦게 띄울 수 있어 "쯤"
      title: const FitLine('매일 밤 ${noteHour - 12}시쯤'),
      subtitle: FlowText(
        '${josa(dog.name, '이', '가')} 내일 운세를 알려 줘요',
        style: _soft,
      ),
      value: on,
      onChanged: (v) {
        HapticFeedback.selectionClick();
        onChanged(v);
      },
    ),
  ]);
}

/// 기간 운세 한 벌: 도장 + 분야별 + 행운. 오늘 탭과 기간 화면이 같이 쓴다.
class _FortuneBody extends StatelessWidget {
  final PeriodFortune pf;
  final String headline, caption;
  final String? intro;
  final List<(String, String)> extraLucky;
  final int lucky;
  const _FortuneBody(
    this.pf, {
    required this.headline,
    required this.caption,
    this.intro,
    this.extraLucky = const [],
    required this.lucky,
  });

  @override
  Widget build(BuildContext context) {
    final best = pf.areas.reduce((a, b) => a.score >= b.score ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ScoreRow(
          score: _Score(pf.total),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FlowText(caption, style: _soft),
              const SizedBox(height: 4),
              WordRise(headline, style: _serif(28)),
              if (pf.harmony || pf.clash) ...[
                const SizedBox(height: 4),
                FlowText(
                  pf.harmony ? '나와 손잡는 기운' : '나와 부딪히는 기운',
                  style: TextStyle(
                    fontSize: 12,
                    color: pf.harmony ? _seal : _inkSoft,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (intro != null) ...[
          const SizedBox(height: 16),
          FlowText(intro!, style: const TextStyle(fontSize: 16, height: 1.6)),
        ],
        _Section('분야별 운세', [
          for (final a in pf.areas) _AreaRow(a, best: a == best),
        ]),
        _Section('행운 챙기기', [
          _Power(
            extraLucky.isEmpty ? '채울 기운' : '오늘 채울 기운',
            lucky,
            '${luckyColor(lucky)}이 행운을 불러요.',
          ),
          const SizedBox(height: 16),
          const Divider(),
          for (final (k, v) in [
            ('음식', pf.lucky[0]),
            ('물건', pf.lucky[1]),
            ...extraLucky,
          ]) ...[_Lucky(k, v), const Divider()],
          _Lucky('조심', pf.caution, color: _ink),
        ]),
      ],
    );
  }
}

/// 분야 한 줄: 아이콘 · 이름 · 점수 막대. 누르면 풀이가 펼쳐진다.
class _AreaRow extends StatefulWidget {
  final AreaFortune a;
  final String? label; // 기본은 분야 이름
  final bool open, best; // best: 이 목록에서 가장 좋은 하나만 빨강
  const _AreaRow(this.a, {this.label, this.open = false, this.best = false});
  @override
  State<_AreaRow> createState() => _AreaRowState();
}

class _AreaRowState extends State<_AreaRow> {
  late bool open = widget.open;
  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    return InkWell(
      onTap: () => setState(() => open = !open),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // 기간 이름을 줄 때는 분야가 모두 같으니 그림을 되풀이하지 않는다
                if (widget.label == null) ...[
                  Image.asset(_areaIcon(a.area), width: 40, height: 40),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitLine(
                        widget.label ?? '${a.area.ko}운',
                        style: _serif(widget.label == null ? 16 : 20),
                      ),
                      FlowText(a.summary, style: _soft),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${a.score}',
                  style: _serif(20, color: widget.best ? _seal : _ink),
                ),
                Icon(
                  open ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                  color: _inkSoft,
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: a.score / 100,
              minHeight: 3,
              color: widget.best ? _seal : _ink,
              backgroundColor: _rule,
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              alignment: Alignment.topCenter,
              child: open
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: FlowText(
                        a.text,
                        style: const TextStyle(fontSize: 16, height: 1.6),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// 운세 모음 탭
class _MoreTab extends StatelessWidget {
  final Dog dog;
  final Profile profile;
  final Saju saju;
  final DateTime now;
  const _MoreTab({
    required this.dog,
    required this.profile,
    required this.saju,
    required this.now,
  });

  static const _hook = {
    Area.money: '돈이 들어올까?',
    Area.love: '설레는 일이 생길까?',
    Area.work: '일·공부, 잘 풀릴까?',
    Area.health: '컨디션은 어떨까?',
    Area.people: '사람 복이 있을까?',
  };

  void _open(BuildContext context, Widget page) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Widget _period(
    BuildContext context,
    String title,
    PeriodFortune pf, {
    String? caption,
    String? mood,
  }) => _PeriodPage(
    dog: dog,
    lucky: saju.luckyElem,
    title: title,
    pf: pf,
    caption: caption ?? pf.periodLabel,
    mood: mood,
  );

  @override
  Widget build(BuildContext context) {
    final next = now.year + 1;
    final newYear = now.month >= 11;
    Widget monthPage() =>
        _period(context, '이번 달 운세', monthFortune(saju, profile.male, now));
    Widget newYearPage() => _period(
      context,
      '$next 신년운세',
      yearFortune(saju, profile.male, next),
      mood: 'hanbok',
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
      children: [
        LineStagger([
          FitLine('뭐가 궁금해요?', style: _serif(28)),
          const SizedBox(height: 4),
          FlowText('${josa(dog.name, '이', '가')} 더 자세히 봐줄게요.', style: _soft),
        ]),
        const SizedBox(height: 16),
        // 지금 가장 볼 만한 운세 하나를 강아지가 권한다(11~12월은 신년, 그 밖엔 이번 달)
        Row(
          children: [
            LivelyDog(dog, size: 128, mood: newYear ? 'hanbok' : null),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitLine(
                    newYear ? '$next년은' : '${now.month}월은',
                    style: _serif(20),
                  ),
                  FitLine(newYear ? '어떤 해일까요?' : '어떤 달일까요?', style: _serif(20)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () =>
                        _open(context, newYear ? newYearPage() : monthPage()),
                    child: FitLine(newYear ? '신년운세 보기' : '이번 달 보기'),
                  ),
                ],
              ),
            ),
          ],
        ),
        _Section('평생 운세', [
          _MenuRow(
            _elemIcon(ganElem(saju.me)),
            '평생 사주풀이',
            '성향 · 연애 · 10년마다 바뀌는 운',
            () => _open(
              context,
              _LifePage(dog: dog, profile: profile, saju: saju, now: now),
            ),
          ),
        ]),
        _Section('기간별 운세', [
          _MenuRow(
            'assets/icons/moon.png',
            '이번 달 운세',
            '${now.year}년 ${now.month}월 흐름',
            () => _open(context, monthPage()),
          ),
          if (newYear)
            _MenuRow(
              'assets/icons/sunrise.png',
              '$next 신년운세',
              '새해에는 어떤 일이?',
              () => _open(context, newYearPage()),
            ),
          _MenuRow(
            _luckIcon,
            '${now.year}년 운세',
            '올해 전체 흐름',
            () => _open(
              context,
              _period(
                context,
                '${now.year}년 운세',
                yearFortune(saju, profile.male, now.year),
              ),
            ),
          ),
          _MenuRow(
            'assets/icons/calendar.png',
            '좋은 날 달력',
            '이번 달 운 좋은 날 찾기',
            () => _open(
              context,
              _CalendarPage(dog: dog, profile: profile, saju: saju, start: now),
            ),
          ),
        ]),
        _Section('분야별 운세', [
          for (final a in Area.values)
            _MenuRow(
              _areaIcon(a),
              '${a.ko}운',
              _hook[a]!,
              () => _open(
                context,
                _AreaPage(
                  dog: dog,
                  profile: profile,
                  saju: saju,
                  area: a,
                  now: now,
                ),
              ),
            ),
        ]),
        _Section('함께 보기', [
          _MenuRow(
            'assets/icons/puzzle.png',
            '궁합 보기',
            '그 사람과 나, 잘 맞을까?',
            () => _open(
              context,
              _CompatPage(dog: dog, profile: profile, saju: saju),
            ),
          ),
        ]),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final String icon, title, sub;
  final VoidCallback onTap;
  const _MenuRow(this.icon, this.title, this.sub, this.onTap);
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Image.asset(icon, width: 40, height: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitLine(title, style: _serif(16)),
                FlowText(sub, style: _soft),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 20, color: _inkSoft),
        ],
      ),
    ),
  );
}

/// 이번 달 · 올해 · 신년 · 하루 운세 화면
class _PeriodPage extends StatelessWidget {
  final Dog dog;
  final String title, caption;
  final PeriodFortune pf;
  final int lucky;
  final String? mood; // 없으면 점수에 맞는 표정
  const _PeriodPage({
    this.mood,
    required this.lucky,
    required this.dog,
    required this.title,
    required this.pf,
    required this.caption,
  });
  @override
  Widget build(BuildContext context) {
    final best = pf.areas.reduce((a, b) => a.score >= b.score ? a : b);
    final worst = pf.areas.reduce((a, b) => a.score <= b.score ? a : b);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
        children: [
          DogTalk(
            dog: dog,
            size: 160,
            mood: mood ?? moodFor(pf.total),
            lines: [
              dog.say('${pf.periodLabel} 운세 봐왔어요. ${best.area.ko}운이 제일 좋아요!'),
              dog.say('${worst.area.ko}운은 살살 다뤄요. ${worst.summary}'),
              ...dog.taps,
            ],
          ),
          const SizedBox(height: 24),
          _FortuneBody(
            pf,
            headline: dayTier(pf.total).replaceFirst(RegExp(r'날$'), '흐름'),
            caption: caption,
            lucky: lucky,
          ),
          const _Footnote(),
        ],
      ),
    );
  }
}

/// 하루 운세 화면(달력 칸, 밤 알림)
Widget _dayPage(Dog dog, Profile profile, DateTime d, {String? title}) =>
    _PeriodPage(
      dog: dog,
      lucky: Saju.of(profile).luckyElem,
      title: title ?? '${d.month}월 ${d.day}일 운세',
      pf: dayFortune(Saju.of(profile), profile.male, d),
      caption: '${d.month}월 ${d.day}일',
    );

/// 한 분야를 기간별로: 오늘부터 7일 흐름 막대 + 오늘 · 이번 달 · 올해(· 내년)
class _AreaPage extends StatelessWidget {
  final Dog dog;
  final Profile profile;
  final Saju saju;
  final Area area;
  final DateTime now;
  const _AreaPage({
    required this.dog,
    required this.profile,
    required this.saju,
    required this.area,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final m = profile.male;
    final week = [for (var i = 0; i < 7; i++) now.add(Duration(days: i))];
    final scores = [for (final d in week) dayFortune(saju, m, d)[area].score];
    final bestI = scores.indexOf(scores.reduce(max));
    final today = dayFortune(saju, m, now)[area];
    final periods = [
      ('오늘', today),
      ('${now.month}월', monthFortune(saju, m, now)[area]),
      ('${now.year}년', yearFortune(saju, m, now.year)[area]),
      if (now.month >= 11)
        ('${now.year + 1}년', yearFortune(saju, m, now.year + 1)[area]),
    ];
    final top = periods.map((p) => p.$2.score).reduce(max);
    const wd = ['월', '화', '수', '목', '금', '토', '일'];
    String dayName(int i) => i == 0
        ? '오늘'
        : i == 1
        ? '내일'
        : '${week[i].month}월 ${week[i].day}일(${wd[week[i].weekday - 1]})';
    return Scaffold(
      appBar: AppBar(title: Text('${area.ko}운')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
        children: [
          DogTalk(
            dog: dog,
            size: 150,
            mood: area.name, // 재물운이면 복주머니, 애정운이면 하트…
            lines: [
              dog.say('앞으로 일주일 중엔 ${dayName(bestI)}이 ${area.ko}운이 제일 좋아요!'),
              dog.say(today.summary),
              ...dog.taps,
            ],
          ),
          _Section('앞으로 7일 흐름', [
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${scores[i]}',
                              style: _serif(
                                12,
                                color: i == bestI ? _seal : _inkSoft,
                              ),
                            ),
                            const SizedBox(height: 4),
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: scores[i] / 100),
                              duration: Duration(milliseconds: 400 + 80 * i),
                              curve: Curves.easeOutCubic,
                              builder: (context, v, _) => Container(
                                width: 16,
                                height: 80 * v,
                                decoration: BoxDecoration(
                                  color: i == bestI ? _seal : _ink,
                                  borderRadius: _corner,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              i == 0
                                  ? '오늘'
                                  : i == 1
                                  ? '내일'
                                  : wd[week[i].weekday - 1],
                              style: TextStyle(
                                fontSize: 12,
                                color: i == 0 ? _ink : _inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ]),
          _Section('기간별로 보기', [
            for (final (i, (label, a)) in periods.indexed)
              _AreaRow(a, label: label, open: i == 0, best: a.score == top),
          ]),
          const _Footnote(),
        ],
      ),
    );
  }
}

/// 평생 사주풀이: 타고난 성향 · 연애 스타일 · 대운(10년마다 바뀌는 운). 결과를 크게 먼저, 근거는 작게.
class _LifePage extends StatelessWidget {
  final Dog dog;
  final Profile profile;
  final Saju saju;
  final DateTime now;
  const _LifePage({
    required this.dog,
    required this.profile,
    required this.saju,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final nature = natureOf(saju);
    final love = loveOf(saju, profile.male);
    final mate = mateOf(saju, profile.male, now.year);
    final stars = starsOf(saju);
    final lucks = lifeLuck(profile);
    final wealth = wealthFlow(profile);
    final years = nextYears(saju, profile.male, now.year);
    final cur = lucks.firstWhere(
      (l) => l.startYear <= now.year && now.year <= l.endYear,
      orElse: () => lucks.first,
    );
    final started = cur.startYear <= now.year;
    final rich = wealth.indexOf(wealth.reduce(max));
    final lean = wealth.indexOf(wealth.reduce(min));
    // 빨강은 조심할 게 없는 해 가운데 가장 좋은 하나에만
    final calm = years.where((y) => y.samjae == null && !y.clash);
    final bestYear = calm.isEmpty ? null : calm.reduce((a, b) => b.score > a.score ? b : a);
    const body = TextStyle(fontSize: 16, height: 1.6);
    const note = TextStyle(fontSize: 12, color: _inkSoft);
    return Scaffold(
      appBar: AppBar(title: const Text('평생 사주풀이')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
        children: [
          DogTalk(
            dog: dog,
            size: 160,
            mood: 'happy',
            lines: [
              dog.say('${profile.name}의 평생 사주 다 봐왔어요!'),
              dog.say('타고난 성향은 ${nature.title}, 딱 보여요!'),
              dog.say('지금은 ${cur.headline}이에요.'),
              ...dog.taps,
            ],
          ),
          _Section('타고난 성향', [
            FlowText(josa(profile.name, '은', '는'), style: _soft),
            const SizedBox(height: 4),
            FlowText(nature.title, style: _serif(28)),
            const SizedBox(height: 8),
            FlowText(nature.text, style: body),
            const SizedBox(height: 8),
            _Lucky('맞는 일', nature.jobs),
            const Divider(),
            _Lucky('조심', nature.caution),
            const SizedBox(height: 8),
            FlowText(nature.why, style: note),
          ]),
          _Section('타고난 별', [
            if (stars.isEmpty)
              const FlowText('한쪽으로 튀는 별 없이 고르게 갖춘 사주예요. 어디서든 무난하게 어울려요.', style: body)
            else
              for (final (i, k) in stars.indexed) ...[
                if (i > 0) const Divider(height: 24),
                FlowText(starInfo[k].$1, style: _serif(20)),
                const SizedBox(height: 4),
                FlowText(starInfo[k].$2, style: body),
              ],
          ]),
          _DogPanel(dog, 'love', dog.say('이제 연애 얘기도 해 볼까요?')),
          _Section('연애 스타일', [
            FlowText(love.title, style: _serif(28)),
            const SizedBox(height: 8),
            FlowText(love.text, style: body),
            const SizedBox(height: 8),
            FlowText(love.stars, style: body),
            if (love.charm != null) ...[
              const SizedBox(height: 8),
              FlowText(love.charm!, style: body),
            ],
          ]),
          _Section('미래의 짝', [
            Row(
              children: [
                Image.asset(_elemIcon(love.partnerElem), width: 56, height: 56),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FlowText(partnerOf[love.partnerElem], style: _serif(20)),
                      FlowText(
                        '${elemKo[love.partnerElem]} 기운이 많은 사람과 잘 맞아요',
                        style: _soft,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Tags('하는 일', mate.jobs),
            _Tags('분위기', mate.mood),
            _Tags('연애할 때', [mate.dating]),
            if (mate.years.isNotEmpty)
              _Tags('인연이 오는 해', [for (final y in mate.years) '$y년'], first: true),
          ]),
          _DogPanel(dog, 'money', dog.say('돈 얘기는 귀를 쫑긋 세우고 들어요!'), right: true),
          _Section('평생 재물 흐름', [
            FlowText('가장 크게 불어나는 때', style: _soft),
            const SizedBox(height: 4),
            FlowText('${wealthLabel[rich]} · ${wealthAges[rich]}', style: _serif(28)),
            const SizedBox(height: 16),
            _WealthChart(wealth, best: rich),
            const SizedBox(height: 16),
            FlowText(
              rich == lean
                  ? '평생 재물이 고르게 들어와요.'
                  : '${wealthLabel[lean]}에는 크게 벌기보다 새는 돈을 막는 데 힘을 써요. '
                      '그때 모아 둔 게 ${wealthLabel[rich]}에 크게 불어나요.',
              style: body,
            ),
            const SizedBox(height: 8),
            const FlowText('10년마다 바뀌는 큰 흐름에서 재물 기운만 따로 모았어요.', style: note),
          ]),
          _Section('평생 운 흐름', [
            FlowText(
              started
                  ? '지금 ${cur.startAge}~${cur.endAge}세'
                  : '${cur.startAge}세부터',
              style: _soft,
            ),
            const SizedBox(height: 4),
            FlowText(cur.headline, style: _serif(28)),
            const SizedBox(height: 8),
            FlowText(cur.text, style: body),
            const SizedBox(height: 16),
            for (final l in lucks) ...[
              const Divider(),
              _LuckRow(l, now: started && identical(l, cur)),
            ],
            const Divider(),
            const SizedBox(height: 8),
            FlowText(
              '태어난 달을 기준으로 10년마다 큰 흐름이 바뀌어요. '
              '${josa(profile.name, '은', '는')} ${lucks.first.startAge}살에 첫 흐름이 시작됐어요.'
              '${profile.timeKnown ? '' : ' 태어난 시간을 몰라서 시작 나이는 1년쯤 다를 수 있어요.'}',
              style: note,
            ),
          ]),
          _DogPanel(dog, 'think', dog.say('가까운 5년은 제가 꼼꼼히 짚어 줄게요.')),
          _Section('앞으로 5년', [
            for (final (i, y) in years.indexed) ...[
              if (i > 0) const Divider(),
              _YearRow(y, ddi[yearPillar(y.year).zhi], best: identical(y, bestYear)),
            ],
            const SizedBox(height: 8),
            const FlowText('삼재는 띠마다 12년에 한 번, 3년씩 조심하라는 때예요.', style: note),
          ]),
          const _Footnote(),
        ],
      ),
    );
  }
}

/// 웹툰 칸처럼 끼어드는 강아지 한 컷: 말풍선 + 작은 강아지(소품 표정). 왼쪽·오른쪽을 번갈아 둔다.
class _DogPanel extends StatelessWidget {
  final Dog dog;
  final String mood, text;
  final bool right;
  const _DogPanel(this.dog, this.mood, this.text, {this.right = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 32),
    child: Column(
      crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: SpeechBubble(text),
        ),
        LivelyDog(dog, size: 112, mood: mood),
      ],
    ),
  );
}

/// 이름 + 테두리 칩 줄. [first] 면 첫 칩만 인주색(목록에서 가장 좋은 하나).
class _Tags extends StatelessWidget {
  final String label;
  final List<String> tags;
  final bool first;
  const _Tags(this.label, this.tags, {this.first = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FlowText(label, style: const TextStyle(fontSize: 12, color: _inkSoft)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, t) in tags.indexed)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: first && i == 0 ? _seal : _ink),
                  borderRadius: _corner,
                ),
                child: FlowText(
                  t,
                  style: TextStyle(fontSize: 14, color: first && i == 0 ? _seal : _ink),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

/// 초년·청년·중년·말년 재물 곡선. 가장 높은 때만 인주색 점.
class _WealthChart extends StatelessWidget {
  final List<int> values;
  final int best;
  const _WealthChart(this.values, {required this.best});
  @override
  Widget build(BuildContext context) => Semantics(
    label: [for (final (i, v) in values.indexed) '${wealthLabel[i]} $v점'].join(', '),
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Column(
        children: [
          SizedBox(
            height: 120,
            width: double.infinity,
            child: CustomPaint(painter: _WealthPainter(values, best)),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final (i, l) in wealthLabel.indexed)
                Expanded(
                  child: Text(
                    l,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: i == best ? _seal : _inkSoft),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _WealthPainter extends CustomPainter {
  final List<int> values;
  final int best;
  _WealthPainter(this.values, this.best);
  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce(min) - 10, hi = values.reduce(max) + 6;
    Offset at(int i) => Offset(
      size.width * (i + 0.5) / values.length,
      size.height * (1 - (values[i] - lo) / (hi - lo)),
    );
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), Paint()..color = _rule);
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = at(i - 1), b = at(i);
      final mx = (a.dx + b.dx) / 2;
      path.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(at(i), i == best ? 6 : 4, Paint()..color = i == best ? _seal : _ink);
    }
  }

  @override
  bool shouldRepaint(_WealthPainter old) => old.values != values || old.best != best;
}

/// 앞으로 5년 한 줄: 해 · 띠 · 제목 · 점수 막대. 가장 좋은 해만 인주색.
class _YearRow extends StatelessWidget {
  final YearNote y;
  final String animal;
  final bool best;
  const _YearRow(this.y, this.animal, {required this.best});
  @override
  Widget build(BuildContext context) {
    final color = best ? _seal : _ink;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${y.year}년', style: TextStyle(fontSize: 14, color: color)),
                  Text('$animal띠 해', style: const TextStyle(fontSize: 12, color: _inkSoft)),
                ],
              ),
            ),
            Expanded(
              child: FlowText(y.title, style: TextStyle(fontSize: 14, color: color)),
            ),
            const SizedBox(width: 8),
            Container(
              width: 64,
              height: 4,
              alignment: Alignment.centerLeft,
              decoration: const BoxDecoration(color: _rule, borderRadius: _corner),
              child: FractionallySizedBox(
                widthFactor: y.score / 100,
                child: Container(
                  decoration: BoxDecoration(color: color, borderRadius: _corner),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 대운 한 줄: 나이 · 이름 · 점수 막대. 지금 10년만 인주색.
class _LuckRow extends StatelessWidget {
  final LifeLuck luck;
  final bool now;
  const _LuckRow(this.luck, {required this.now});
  @override
  Widget build(BuildContext context) {
    final color = now ? _seal : _ink;
    // 막대가 있는 줄은 다른 점수 줄처럼 글자를 1.3배까지만 키운다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              child: Text(
                '${luck.startAge}~${luck.endAge}세',
                style: TextStyle(fontSize: 12, color: now ? _seal : _inkSoft),
              ),
            ),
            Expanded(
              child: FlowText(
                now ? '${luck.title} · 지금' : luck.title,
                style: TextStyle(fontSize: 14, color: color),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 64,
              height: 4,
              alignment: Alignment.centerLeft,
              decoration: const BoxDecoration(
                color: _rule,
                borderRadius: _corner,
              ),
              child: FractionallySizedBox(
                widthFactor: luck.score / 100,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: _corner,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 좋은 날 달력: 날마다 총운, 누르면 그날 운세
class _CalendarPage extends StatefulWidget {
  final Dog dog;
  final Profile profile;
  final Saju saju;
  final DateTime start;
  const _CalendarPage({
    required this.dog,
    required this.profile,
    required this.saju,
    required this.start,
  });
  @override
  State<_CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<_CalendarPage> {
  late DateTime month = DateTime(widget.start.year, widget.start.month);

  @override
  Widget build(BuildContext context) {
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final scores = [
      for (var d = 1; d <= days; d++)
        dayScore(
          widget.saju,
          widget.profile.male,
          DateTime(month.year, month.month, d),
        ),
    ];
    final best = scores.indexOf(scores.reduce(max)) + 1;
    final lead = DateTime(month.year, month.month).weekday % 7; // 일요일 시작
    final t = DateUtils.dateOnly(widget.start);
    return Scaffold(
      appBar: AppBar(title: const Text('좋은 날 달력')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
        children: [
          DogTalk(
            dog: widget.dog,
            size: 140,
            mood: 'happy',
            lines: [
              widget.dog.say(
                '${month.month}월에는 $best일이 제일 좋아요! 중요한 약속은 그날로 잡아 봐요.',
              ),
              widget.dog.say('빨간 칸이 운 좋은 날이에요.'),
              ...widget.dog.taps,
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton(
                tooltip: '이전 달',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(
                  () => month = DateTime(month.year, month.month - 1),
                ),
              ),
              Expanded(
                child: RollText(
                  '${month.year}년 ${month.month}월',
                  style: _serif(20),
                ),
              ),
              IconButton(
                tooltip: '다음 달',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(
                  () => month = DateTime(month.year, month.month + 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final w in ['일', '월', '화', '수', '목', '금', '토'])
                Expanded(
                  child: Text(
                    w,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: _inkSoft),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.8,
            children: [
              for (var i = 0; i < lead; i++) const SizedBox(),
              for (var d = 1; d <= days; d++)
                _dayCell(
                  DateTime(month.year, month.month, d),
                  scores[d - 1],
                  t,
                ),
            ],
          ),
          const SizedBox(height: 16),
          const FlowText(
            '빨간 칸은 $goodScore점 이상인 날이에요. 날짜를 누르면 그날 운세가 나와요.',
            style: _soft,
          ),
          const _Footnote(),
        ],
      ),
    );
  }

  Widget _dayCell(DateTime d, int s, DateTime today) {
    final good = s >= goodScore;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _dayPage(widget.dog, widget.profile, d),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: good ? _seal.withValues(alpha: 0.12) : null,
          border: Border.all(
            color: d == today ? _ink : (good ? _seal : _rule),
            width: d == today ? 1.5 : 1,
          ),
          borderRadius: _corner,
        ),
        // 글자를 크게 쓰는 폰에서도 칸을 넘치지 않게 줄인다
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              Text(
                '${d.day}',
                style: TextStyle(fontSize: 14, color: good ? _seal : _ink),
              ),
              Text('$s', style: _serif(12, color: good ? _seal : _inkSoft)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 궁합: 상대 정보 입력 → 도장 점수 + 풀이
class _CompatPage extends StatefulWidget {
  final Dog dog;
  final Profile profile;
  final Saju saju;
  const _CompatPage({
    required this.dog,
    required this.profile,
    required this.saju,
  });
  @override
  State<_CompatPage> createState() => _CompatPageState();
}

class _CompatPageState extends State<_CompatPage> {
  final name = TextEditingController();
  final scroll = ScrollController();
  bool male = true;
  Ymd date = (1995, 1, 1);
  bool lunar = false, leap = false, timeKnown = false;
  DateTime time = DateTime(2000, 1, 1, 12);
  Relation rel = Relation.lover;
  Saju? other; // 결과를 보는 중이면 상대 사주

  Compat? get _result => switch (other) {
    null => null,
    final o => compat(
      widget.saju,
      o,
      rel,
      male: widget.profile.male,
      otherMale: male,
    ),
  };

  @override
  void dispose() {
    name.dispose();
    scroll.dispose();
    super.dispose();
  }

  String get _who => name.text.trim().isEmpty ? '그 사람' : name.text.trim();

  /// 가장 중요한 풀이의 첫 문장
  String _firstLine(Compat r) => '${r.lines.first.split('. ').first}.';

  void _see() {
    final error = birthError(date, lunar: lunar, leap: leap);
    if (error != null) return showAppSnack(context, error);
    final d = birthOf(date, lunar: lunar, leap: leap)!;
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    setState(
      () => other = Saju.of(
        Profile(
          _who,
          male,
          d.copyWith(hour: time.hour, minute: time.minute),
          timeKnown,
        ),
      ),
    );
    scroll.jumpTo(0);
  }

  void _shareCompat(Compat r) {
    final dog = widget.dog;
    final them = other!;
    (String, String) names(bool show) =>
        show ? (widget.profile.name, _who) : ('나', '그 사람');
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _SharePage(
          title: '궁합 카드',
          card: (show) => _CardFrame(
            caption: '${rel.ko} 궁합',
            child: Column(
              children: [
                _Bubble(
                  FlowText(
                    dog.say(_firstLine(r)),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: _ink,
                    ),
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    child: SizedBox(
                      width: 304,
                      child: _Pair(
                        dog: dog,
                        them: them,
                        rel: rel,
                        a: names(show).$1,
                        b: names(show).$2,
                        mood: moodFor(r.score) ?? 'happy',
                        size: 128,
                        still: true,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                FitLine(r.title, style: _serif(28)),
                _Score(r.score, size: 52),
              ],
            ),
          ),
          text: (show) =>
              '우리는 ${r.title}! ${josa(dog.name, '이', '가')} 봐준 ${names(show).$1} × ${names(show).$2} ${rel.ko} 궁합은 ${r.score}점. 너는 누구랑 볼래?\n${storeFooter()}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final relation = SegmentedButton<Relation>(
      showSelectedIcon: false,
      expandedInsets: EdgeInsets.zero,
      segments: [
        for (final x in Relation.values)
          ButtonSegment(value: x, label: FitLine(x.ko)),
      ],
      selected: {rel},
      onSelectionChanged: (s) => setState(() => rel = s.first),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('궁합 보기')),
      bottomNavigationBar: r != null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: FilledButton(
                  onPressed: _see,
                  child: const Text('궁합 보기'),
                ),
              ),
            ),
      body: ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
        children: [
          if (r == null) ...[
            DogTalk(
              dog: widget.dog,
              size: 110,
              mood: 'think',
              lines: [
                widget.dog.say('궁금한 사람의 생일을 알려 주세요. 둘 사이를 봐줄게요.'),
                ...widget.dog.taps,
              ],
            ),
            const SizedBox(height: 16),
          ],
          relation,
          SizedBox(height: r == null ? 8 : 24),
          if (r == null) ...[
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: '상대 이름(별명)'),
            ),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('여자')),
                ButtonSegment(value: true, label: Text('남자')),
              ],
              selected: {male},
              onSelectionChanged: (s) => setState(() => male = s.first),
            ),
            const SizedBox(height: 16),
            const Text('상대 생일', style: _soft),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('양력')),
                ButtonSegment(value: true, label: Text('음력')),
              ],
              selected: {lunar},
              onSelectionChanged: (s) => setState(() {
                lunar = s.first;
                date = switchCalendar(date, toLunar: lunar);
              }),
            ),
            if (lunar)
              CheckboxListTile(
                value: leap,
                onChanged: (v) => setState(() => leap = v!),
                title: const Text('윤달이에요'),
                contentPadding: EdgeInsets.zero,
              ),
            SizedBox(
              height: 180,
              child: BirthWheel(
                lunar: lunar,
                leap: leap,
                value: date,
                onChanged: (d) => date = d,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const FlowText('태어난 시간도 알아요'),
              value: timeKnown,
              onChanged: (v) => setState(() => timeKnown = v),
            ),
            if (timeKnown)
              SizedBox(
                height: 180,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  initialDateTime: time,
                  onDateTimeChanged: (t) => time = t,
                ),
              ),
          ] else ...[
            Center(
              child: SpeechBubble(
                key: ValueKey(rel),
                widget.dog.say(_firstLine(r)),
              ),
            ),
            _Pair(
              key: ValueKey((rel, 'pair')),
              dog: widget.dog,
              them: other!,
              rel: rel,
              a: widget.profile.name,
              b: _who,
              mood: moodFor(r.score),
              size: 144,
            ),
            const SizedBox(height: 20),
            Center(child: BlurInText(r.title, style: _serif(28))),
            const SizedBox(height: 8),
            Center(child: _Score(r.score, key: ValueKey(rel), size: 72)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _shareCompat(r),
              icon: const Icon(Icons.ios_share),
              label: const Text('궁합 카드 보내기'),
            ),
            _Section('둘 사이 풀이', [
              for (final (what, text) in r.parts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FlowText(what, style: _soft),
                      const SizedBox(height: 4),
                      FlowText(
                        text,
                        style: const TextStyle(fontSize: 16, height: 1.6),
                      ),
                    ],
                  ),
                ),
            ]),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => setState(() => other = null),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: _ink,
                side: const BorderSide(color: _ink),
                shape: const RoundedRectangleBorder(borderRadius: _corner),
              ),
              child: const Text('다른 사람 보기'),
            ),
            const _Footnote(),
          ],
        ],
      ),
    );
  }
}

/// 내 사주 탭: 결과(어떤 사람 · 많고 부족한 기운)를 크게, 근거(개수 · 여덟 글자)는 아래에 작게.
class _SajuTab extends StatelessWidget {
  final Dog dog;
  final Profile profile;
  final Saju saju;
  const _SajuTab({
    required this.dog,
    required this.profile,
    required this.saju,
  });
  @override
  Widget build(BuildContext context) {
    final b = profile.birth;
    final born = [
      '${b.year}년',
      '${b.month}월',
      '${b.day}일',
      profile.timeKnown ? TimeOfDay.fromDateTime(b).format(context) : '모름',
    ];
    final (nature, trait) = dayMaster[saju.me];
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
      children: [
        LineStagger([
          FlowText(
            '${josa(profile.name, '은', '는')} ${ddi[saju.pillars[0]!.zhi]}띠,',
            style: const TextStyle(fontSize: 16, color: _inkSoft),
          ),
          const SizedBox(height: 4),
          FitLine('$nature 같은 사람', style: _serif(32)),
        ]),
        const SizedBox(height: 12),
        FlowText(
          dog.say(trait),
          style: const TextStyle(fontSize: 16, height: 1.6),
        ),
        _Section('내가 가진 기운', [
          _Power('많은 기운', saju.strongElem, elemMany[saju.strongElem]),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          _Power('부족한 기운', saju.weakElem, elemLack[saju.weakElem]),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          _Power('채우면 좋은 기운', saju.luckyElem, elemNeed[saju.luckyElem]),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              for (var e = 0; e < 5; e++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(_elemIcon(e), width: 20, height: 20),
                    const SizedBox(width: 4),
                    Text('${elemKo[e]} ${saju.elemCount[e]}', style: _soft),
                  ],
                ),
            ],
          ),
        ]),
        _Section('사주 여덟 글자', [
          const FlowText('태어난 때를 글자로 옮긴 거예요. 위 결과는 여기서 나왔어요.', style: _soft),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (i, label) in ['해', '달', '날', '시간'].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                _PillarBox(label, born[i], saju.pillars[i]),
              ],
            ],
          ),
        ]),
        const _Footnote(),
        const _PrivacyLink(),
      ],
    );
  }
}

/// 많은·부족한 기운 한 줄: 그림 · 이름 크게 · 무슨 뜻인지 한마디.
class _Power extends StatelessWidget {
  final String label, meaning;
  final int elem;
  const _Power(this.label, this.elem, this.meaning);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Image.asset(_elemIcon(elem), width: 80, height: 80),
      const SizedBox(width: 20),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FlowText(label, style: _soft),
            FitLine(elemKo[elem], style: _serif(28)),
            const SizedBox(height: 4),
            FlowText(
              meaning,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
          ],
        ),
      ),
    ],
  );
}

/// 점수: "70점"을 크게, 吉 은 그 아래 작은 도장. 결과가 공개될 때 도장이 쿵 찍힌다.
class _Score extends StatelessWidget {
  final int score;
  final double size;
  const _Score(this.score, {super.key, this.size = 56});
  String get word => score >= goodScore
      ? '大吉'
      : score > badScore
      ? '吉'
      : '小吉';

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$score점',
    excludeSemantics: true,
    child: MediaQuery.withNoTextScaling(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: score.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text.rich(
              TextSpan(
                text: '${v.round()}',
                children: [
                  TextSpan(
                    text: '점',
                    style: TextStyle(fontSize: size * 0.45),
                  ),
                ],
              ),
              style: _serif(size, color: _seal).copyWith(height: 1.1),
            ),
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeInCubic,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.scale(scale: 1.8 - 0.8 * t, child: child),
            ),
            child: Transform.rotate(
              angle: -0.07,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: _seal, borderRadius: _corner),
                child: Text(
                  word,
                  style: _serif(14, color: _paper).copyWith(height: 1.2),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 나란히 앉은 두 강아지: 내 강아지 · 관계 그림 · 상대 강아지(마주 보게 뒤집음)
class _Pair extends StatelessWidget {
  final Dog dog;
  final Saju them;
  final Relation rel;
  final String a, b;
  final String? mood;
  final double size;
  final bool still; // 공유 카드는 그림으로 찍어야 해서 움직이지 않는다
  const _Pair({
    super.key,
    required this.dog,
    required this.them,
    required this.rel,
    required this.a,
    required this.b,
    required this.mood,
    required this.size,
    this.still = false,
  });

  /// 상대 강아지는 타고난 기운으로 정한다. 내 강아지와 같으면 다음 강아지
  Dog get _other {
    final i = ganElem(them.me);
    return dogs[i] == dog ? dogs[(i + 1) % dogs.length] : dogs[i];
  }

  Widget _one(Dog d, String name, {bool flip = false}) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.flip(
          flipX: flip,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: still
                ? Image.asset(
                    _dogAsset(d, mood),
                    width: size,
                    height: size,
                    errorBuilder: (_, _, _) =>
                        Image.asset(_dogAsset(d), width: size, height: size),
                  )
                : LivelyDog(d, size: size, mood: mood),
          ),
        ),
        const SizedBox(height: 4),
        FitLine(name, style: _serif(16)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _one(dog, a),
      Image.asset(
        _areaIcon(switch (rel) {
          Relation.lover => Area.love,
          Relation.friend => Area.people,
          Relation.coworker => Area.work,
        }),
        width: 36,
        height: 36,
      ),
      _one(_other, b, flip: true),
    ],
  );
}

/// 점수 + 옆에 붙는 제목. 옆 칸이 좁아서 글자는 1.3배까지만 키운다.
class _ScoreRow extends StatelessWidget {
  final Widget score, child;
  const _ScoreRow({required this.score, required this.child});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      score,
      const SizedBox(width: 24),
      Expanded(
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: child,
        ),
      ),
    ],
  );
}

/// 카드 대신 먹선으로 나눈 단락
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section(this.title, this.children);
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 24),
      const Divider(),
      const SizedBox(height: 24),
      Text(title, style: _serif(20)),
      const SizedBox(height: 12),
      ...children,
    ],
  );
}

class _Lucky extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Lucky(this.label, this.value, {this.color = _inkSoft});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 80),
          child: Text(label, style: TextStyle(fontSize: 14, color: color)),
        ),
        const SizedBox(width: 8),
        Expanded(child: FlowText(value, style: _serif(16))),
      ],
    ),
  );
}

class _Footnote extends StatelessWidget {
  const _Footnote();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 32),
    child: FlowText(
      '재미로 보는 운세예요. 중요한 결정은 스스로 해요',
      style: TextStyle(fontSize: 12, color: _inkSoft),
    ),
  );
}

/// 내 사주 탭 맨 아래. 스토어 심사에 앱 안 링크가 필요하다.
class _PrivacyLink extends StatelessWidget {
  const _PrivacyLink();

  Future<void> _open(BuildContext context) async {
    var ok = false;
    try {
      ok = await launchUrl(
        Uri.parse(privacyUrl),
        mode: LaunchMode.inAppBrowserView,
      );
    } on PlatformException {
      // 아래 안내로 이어진다
    }
    if (!ok && context.mounted) {
      showAppSnack(context, '페이지를 열지 못했어요. 인터넷 연결을 확인해 주세요');
    }
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(
      onPressed: () => _open(context),
      style: TextButton.styleFrom(
        foregroundColor: _inkSoft,
        padding: EdgeInsets.zero,
        minimumSize: const Size(48, 48),
      ),
      child: const Text(
        '개인정보 처리방침',
        style: TextStyle(fontSize: 12, decoration: TextDecoration.underline),
      ),
    ),
  );
}

/// 사주 기둥 하나: 천간과 지지를 위아래로 붙여 한 기둥으로 보이게 한다.
class _PillarBox extends StatelessWidget {
  final String label, born; // born: 입력한 생일의 해당 부분(1995년)
  final Pillar? p; // 태어난 시간을 모르면 null
  const _PillarBox(this.label, this.born, this.p);

  // 읽는 법 대신 쉬운 오행 이름을 적어 칸 색의 뜻을 알 수 있게
  Widget _cell(String hanja, int? elem) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 8),
    color: elem == null ? null : _elemColors[elem].withValues(alpha: 0.18),
    child: Column(
      children: [
        Text(hanja, style: _serif(20)),
        Text(
          elem == null ? '모름' : elemKo[elem],
          style: const TextStyle(fontSize: 12, color: _inkSoft),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 14)),
        FitLine(
          '($born)',
          style: const TextStyle(fontSize: 12, color: _inkSoft),
        ),
        const SizedBox(height: 8),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(borderRadius: _corner),
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: _rule),
            borderRadius: _corner,
          ),
          child: Column(
            children: p == null
                ? [_cell('?', null), const Divider(), _cell('?', null)]
                : [
                    _cell(ganHanja[p!.gan], ganElem(p!.gan)),
                    const Divider(),
                    _cell(zhiHanja[p!.zhi], zhiElem(p!.zhi)),
                  ],
          ),
        ),
      ],
    ),
  );
}

// ── 공유 카드 ──────────────────────────────────────────────
// 받는 사람이 귀여워서 저장하고, "내 강아지는 뭐라고 할까?" 궁금해서 설치하게: 강아지 + 도장 점수 + 다섯 강아지 줄

/// 받침 있으면 a, 없으면 b (이/가, 은/는)
String josa(String word, String a, String b) {
  final c = word.runes.last - 0xAC00;
  return word + (c >= 0 && c <= 11171 && c % 28 != 0 ? a : b);
}

/// 표정은 png, 분야별 소품과 한복은 webp
String _dogAsset(Dog d, [String? mood]) => switch (mood) {
  null => 'assets/dogs/${d.image}.png',
  'happy' || 'sad' || 'think' => 'assets/dogs/${d.image}_$mood.png',
  _ => 'assets/dogs/${d.image}_$mood.webp',
};

/// 카드 한 장(360×450 = 4:5, 저장은 1080×1350)
class _ShareCard extends StatelessWidget {
  final Dog dog;
  final String? mood;
  final String caption, bubble, headline;
  final int score;
  final Widget middle;
  const _ShareCard({
    required this.dog,
    required this.mood,
    required this.caption,
    required this.bubble,
    required this.headline,
    required this.score,
    required this.middle,
  });

  @override
  Widget build(BuildContext context) => _CardFrame(
    caption: caption,
    child: Column(
      children: [
        _Bubble(
          FlowText(
            bubble,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, height: 1.4, color: _ink),
          ),
        ),
        // 말풍선이 길면 강아지가 줄어든다
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Image.asset(
                  _dogAsset(dog, mood),
                  errorBuilder: (_, _, _) => Image.asset(_dogAsset(dog)),
                ),
              ),
              const SizedBox(width: 16),
              FittedBox(child: _Score(score, size: 64)),
            ],
          ),
        ),
        const SizedBox(height: 4),
        FitLine(headline, style: _serif(28)),
        const SizedBox(height: 8),
        middle,
      ],
    ),
  );
}

/// 공유 카드 틀: 위는 앱 이름, 아래는 다섯 강아지
class _CardFrame extends StatelessWidget {
  final String caption;
  final Widget child;
  const _CardFrame({required this.caption, required this.child});

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: Container(
      width: 360,
      height: 450,
      color: _paper,
      padding: const EdgeInsets.all(12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          border: Border.all(color: _ink, width: 1.2),
          borderRadius: _corner,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Text('운세왔댕', style: _serif(16)),
                const Spacer(),
                Text(
                  caption,
                  style: const TextStyle(fontSize: 12, color: _inkSoft),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(child: child),
            const SizedBox(height: 12),
            const Divider(height: 1, color: _rule),
            const SizedBox(height: 8),
            Row(
              children: [
                // 다섯 강아지가 줄지어: "나는 어떤 강아지한테 봐 달라지?" 궁금하게
                for (final d in dogs)
                  Align(
                    widthFactor: 0.7,
                    child: Image.asset(_dogAsset(d), width: 32, height: 32),
                  ),
                const SizedBox(width: 12),
                const Expanded(
                  child: FlowText(
                    '다섯 강아지 중 하나가\n내 운세를 봐줘요',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: _inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// 카드 미리보기 + 이름 숨기기 + 공유
class _SharePage extends StatefulWidget {
  final String title;
  final Widget Function(bool showName) card;
  final String Function(bool showName) text;
  const _SharePage({
    required this.title,
    required this.card,
    required this.text,
  });
  @override
  State<_SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<_SharePage> {
  final _key = GlobalKey();
  bool showName = true, busy = false;

  Future<void> _share(Rect? origin) async {
    setState(() => busy = true);
    try {
      final b =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 3);
      final png = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(png, mimeType: 'image/png')],
          fileNameOverrides: const ['unsewatdaeng.png'],
          text: widget.text(showName),
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('카드 공유 실패: $e');
      if (mounted) showAppSnack(context, '카드를 보내지 못했어요. 한 번 더 눌러 주세요');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
      children: [
        Center(
          child: FittedBox(
            child: DecoratedBox(
              decoration: BoxDecoration(border: Border.all(color: _rule)),
              child: RepaintBoundary(key: _key, child: widget.card(showName)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('카드에 이름 넣기'),
          value: showName,
          onChanged: (v) => setState(() => showName = v),
        ),
        const SizedBox(height: 8),
        Builder(
          builder: (btn) => FilledButton.icon(
            onPressed: busy
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    final box = btn.findRenderObject() as RenderBox?;
                    _share(
                      box == null
                          ? null
                          : box.localToGlobal(Offset.zero) & box.size,
                    );
                  },
            icon: busy ? const LinearSpinner() : const Icon(Icons.ios_share),
            label: Text(busy ? '카드 만드는 중' : '공유하기'),
          ),
        ),
        const SizedBox(height: 12),
        const FlowText(
          '생일은 카드에 들어가지 않아요.',
          textAlign: TextAlign.center,
          style: _soft,
        ),
      ],
    ),
  );
}

/// 오늘 운세 카드 화면 열기
void openTodayShare(
  BuildContext context,
  Dog dog,
  Profile profile,
  Saju saju,
  DateTime now,
) {
  final pf = dayFortune(saju, profile.male, now);
  final best = pf.areas.reduce((a, b) => a.score >= b.score ? a : b);
  final tier = dayTier(pf.total);
  String who(bool show) => show ? profile.name : '나';
  HapticFeedback.selectionClick();
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => _SharePage(
        title: '오늘 운세 카드',
        card: (show) => _ShareCard(
          dog: dog,
          mood: moodFor(pf.total) ?? 'happy',
          caption: '${now.month}월 ${now.day}일',
          bubble: dog.say(
            '${who(show)}의 오늘은\n${best.area.ko}운 ${best.score}점!',
          ),
          headline: '${who(show)}의 오늘은 $tier',
          score: pf.total,
          middle: Row(
            children: [
              for (final a in pf.areas)
                Expanded(
                  child: Column(
                    children: [
                      Image.asset(_areaIcon(a.area), width: 24, height: 24),
                      Text(
                        '${a.score}',
                        style: _serif(14, color: a == best ? _seal : _ink),
                      ),
                      Text(
                        a.area.ko,
                        style: const TextStyle(fontSize: 12, color: _inkSoft),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        text: (show) =>
            '${josa(dog.name, '이', '가')} 봐준 ${who(show)}의 오늘 운세는 ${pf.total}점! 너도 강아지한테 오늘 운세 봐 달라고 해 봐.\n${storeFooter()}',
      ),
    ),
  );
}
