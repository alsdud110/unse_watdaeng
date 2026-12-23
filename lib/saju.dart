import 'package:lunar/lunar.dart';

const ganHanja = '甲乙丙丁戊己庚辛壬癸';
const zhiHanja = '子丑寅卯辰巳午未申酉戌亥';
const ganKo = ['갑', '을', '병', '정', '무', '기', '경', '신', '임', '계'];
const zhiKo = ['자', '축', '인', '묘', '진', '사', '오', '미', '신', '유', '술', '해'];
const ddi = ['쥐', '소', '호랑이', '토끼', '용', '뱀', '말', '양', '원숭이', '닭', '개', '돼지'];

/// 오행: 0 목, 1 화, 2 토, 3 금, 4 수
// 오행(목화토금수). 화면 어디서나 이 쉬운 말 하나로만 부른다(대표 결정)
const elemKo = ['나무', '불', '흙', '금', '물'];
const _zhiElem = [4, 2, 0, 0, 2, 1, 1, 2, 3, 3, 2, 4];

int ganElem(int gan) => gan ~/ 2;
int zhiElem(int zhi) => _zhiElem[zhi];

class Pillar {
  final int gan, zhi;
  const Pillar(this.gan, this.zhi);
  factory Pillar.parse(String hanja) =>
      Pillar(ganHanja.indexOf(hanja[0]), zhiHanja.indexOf(hanja[1]));
  String get ko => '${ganKo[gan]}${zhiKo[zhi]}';
  String get hanja => '${ganHanja[gan]}${zhiHanja[zhi]}';
}

/// 일간(me) 기준으로 다른 천간이 어떤 십신인지. 0 비겁, 1 식상, 2 재성, 3 관성, 4 인성
int tenGodGroup(int me, int other) => (ganElem(other) - ganElem(me) + 5) % 5;

String tenGodName(int me, int other) {
  const names = [['비견', '겁재'], ['식신', '상관'], ['편재', '정재'], ['편관', '정관'], ['편인', '정인']];
  return names[tenGodGroup(me, other)][me % 2 == other % 2 ? 0 : 1];
}

class Profile {
  final String name;
  final bool male;
  final DateTime birth; // 양력으로 변환된 출생 일시
  final bool timeKnown;
  Profile(this.name, this.male, this.birth, this.timeKnown);

  Map<String, Object> toJson() =>
      {'name': name, 'male': male, 'birth': birth.toIso8601String(), 'timeKnown': timeKnown};
  static Profile fromJson(Map<String, dynamic> j) =>
      Profile(j['name'], j['male'], DateTime.parse(j['birth']), j['timeKnown']);
}

/// 음력 날짜를 양력으로. 없는 날짜면 null.
DateTime? lunarToSolar(int y, int m, int d, bool leap) {
  try {
    final s = Lunar.fromYmd(y, leap ? -m : m, d).getSolar();
    return DateTime(s.getYear(), s.getMonth(), s.getDay());
  } catch (_) {
    return null;
  }
}

/// 고른 날짜 숫자(년, 월, 일). 음력 2월 30일은 DateTime 에 담을 수 없어 따로 둔다
typedef Ymd = (int, int, int);

/// 음력 그 달의 날수(29·30). 없는 윤달이면 30 으로 두고 birthError 가 알려 준다
int lunarMonthDays(int y, int m, bool leap) =>
    LunarMonth.fromYm(y, leap ? -m : m)?.getDayCount() ?? 30;

/// 고른 생일을 양력으로. 없는 음력 날짜면 null.
DateTime? birthOf(Ymd v, {required bool lunar, required bool leap}) =>
    lunar ? lunarToSolar(v.$1, v.$2, v.$3, leap) : DateTime(v.$1, v.$2, v.$3);

/// 생일로 쓸 수 없으면 알려 줄 말, 괜찮으면 null
String? birthError(Ymd v, {required bool lunar, required bool leap}) {
  final d = birthOf(v, lunar: lunar, leap: leap);
  if (d == null) return '없는 음력 날짜예요. 윤달 여부를 확인해 주세요';
  return d.isAfter(DateTime.now()) ? '아직 오지 않은 날이에요' : null;
}

class Saju {
  final List<Pillar?> pillars; // 년, 월, 일, 시(모르면 null)
  Saju(this.pillars);

  factory Saju.of(Profile p) {
    // shortcut: 서울 경도 기준 30분 보정만 함(출생지·서머타임 보정 없음). 정밀도 요구 시 출생지 입력 추가.
    final t = p.timeKnown ? p.birth.subtract(const Duration(minutes: 30)) : p.birth.copyWith(hour: 12);
    final e = Solar.fromYmdHms(t.year, t.month, t.day, t.hour, t.minute, 0).getLunar().getEightChar();
    return Saju([
      Pillar.parse(e.getYear()),
      Pillar.parse(e.getMonth()),
      Pillar.parse(e.getDay()),
      p.timeKnown ? Pillar.parse(e.getTime()) : null,
    ]);
  }

  Pillar get day => pillars[2]!;
  int get me => day.gan;

  List<int> get elemCount {
    final c = List.filled(5, 0);
    for (final p in pillars.whereType<Pillar>()) {
      c[ganElem(p.gan)]++;
      c[zhiElem(p.zhi)]++;
    }
    return c;
  }

  /// 가장 부족한 오행 = 채워주면 좋은 기운
  int get weakElem {
    final c = elemCount;
    return c.indexOf(c.reduce((a, b) => a < b ? a : b));
  }

  /// 가장 많은 오행 = 넘치는 기운
  int get strongElem {
    final c = elemCount;
    return c.indexOf(c.reduce((a, b) => a > b ? a : b));
  }
}

Pillar todayPillar(DateTime now) =>
    Pillar.parse(Solar.fromYmd(now.year, now.month, now.day).getLunar().getDayInGanZhiExact());

class Fortune {
  final int score;
  final String tenGod, general, money, love, advice;
  final String color, direction;
  final int number;
  final bool clash, harmony;
  Fortune(this.score, this.tenGod, this.general, this.money, this.love, this.advice, this.color,
      this.direction, this.number, this.clash, this.harmony);
}

const _harmony = {0: 1, 1: 0, 2: 11, 11: 2, 3: 10, 10: 3, 4: 9, 9: 4, 5: 8, 8: 5, 6: 7, 7: 6};

/// [male] 을 넘기면 score 가 dayScore 와 같아진다(애정운이 성별에 따라 달라서).
Fortune todayFortune(Saju s, DateTime now, [bool male = false]) {
  final t = todayPillar(now);
  final g = tenGodGroup(s.me, t.gan);
  final clash = (t.zhi - s.day.zhi).abs() == 6;
  final harmony = _harmony[s.day.zhi] == t.zhi;
  final seed = now.year * 372 + now.month * 31 + now.day + s.me * 7 + s.day.zhi;
  final score = dayScore(s, male, now);
  final w = s.weakElem;
  return Fortune(
    score,
    tenGodName(s.me, t.gan),
    _general[g][seed % 2],
    _money[g],
    _love[g],
    clash ? '오늘은 나와 부딪히는 기운이 도는 날이에요. 이동·계약은 한 번 더 확인하고, 말은 천천히 해요.'
        : harmony ? '오늘은 나와 손잡는 기운이 도는 날이에요. 미뤄둔 연락이나 부탁을 꺼내기 좋아요.'
        : _advice[g],
    _color[w],
    _direction[w],
    _numbers[w][seed % 2],
    clash,
    harmony,
  );
}

const _color = ['초록색', '빨간색', '노란색', '흰색', '남색'];
/// 부족한 오행을 채우는 행운 색
String luckyColor(int elem) => _color[elem];
const _direction = ['동쪽', '남쪽', '가운데', '서쪽', '북쪽'];
const _numbers = [[3, 8], [2, 7], [5, 10], [4, 9], [1, 6]];

const _general = [
  ['나와 닮은 기운이 들어오는 날이에요. 친구·동료와 힘을 합치면 일이 술술 풀려요.', '자신감이 차오르는 날이에요. 다만 고집이 세지기 쉬우니 한 발 양보해 봐요.'],
  ['표현력이 빛나는 날이에요. 말·글·아이디어가 평소보다 잘 통해요.', '재능을 보여줄 기회가 오는 날이에요. 하고 싶던 걸 슬쩍 시작해 봐요.'],
  ['실속이 생기는 날이에요. 작은 수입이나 득템이 있을지도 몰라요.', '움직인 만큼 얻는 날이에요. 미뤄둔 일을 처리하면 보상이 따라와요.'],
  ['책임감이 커지는 날이에요. 규칙을 지키면 인정받아요. 대신 조금 피곤해요.', '윗사람의 눈길이 닿는 날이에요. 약속 시간과 마감을 꼭 챙겨요.'],
  ['도움의 손길이 들어오는 날이에요. 배우고 읽고 쉬는 일에 운이 따라요.', '마음이 차분해지는 날이에요. 계획을 세우고 공부하기 딱 좋아요.'],
];
const _money = [
  '같이 쓰는 돈이 나가기 쉬워요. 더치페이가 마음 편해요.',
  '재능이 돈이 되는 흐름이에요. 부업·판매에 작은 기회가 있어요.',
  '재물운이 좋아요. 다만 충동구매는 장바구니에 하루 묵혀요.',
  '고정 지출을 점검하기 좋은 날이에요. 큰 결제는 내일로.',
  '돈보다 정보가 들어오는 날이에요. 좋은 정보가 나중에 돈이 돼요.',
];
const _love = [
  '친구 같은 편안함이 매력이 되는 날이에요.',
  '표현할수록 사랑받는 날! 먼저 연락해 봐요.',
  '설레는 만남이나 데이트 운이 좋아요.',
  '진지하게 이야기하면 더 단단해져요.',
  '조용히 챙겨주는 사람이 곁에 있어요. 고맙다고 말해요.',
];
const _advice = [
  '혼자 다 하려 하지 말고 함께해요.',
  '떠오른 아이디어는 바로 메모해 둬요.',
  '지갑은 열되 영수증은 챙겨요.',
  '무리한 약속은 정중히 거절해도 괜찮아요.',
  '일찍 자면 내일 운까지 좋아져요.',
];

/// 오행이 많을 때 성격(조심할 점은 _caution 과 같은 결)
const elemMany = [
  '시작이 빠르고 새로운 걸 좋아해요. 대신 고집이 세질 때가 있어요.',
  '열정이 넘치고 표현이 시원해요. 대신 욱하기 쉬워요.',
  '듬직하고 잘 흔들리지 않아요. 대신 걱정을 쌓아 두기 쉬워요.',
  '맺고 끊는 게 분명해요. 대신 말투가 날카로워지기 쉬워요.',
  '생각이 깊고 눈치가 빨라요. 대신 생각만 하다 미루기 쉬워요.',
];

/// 오행이 부족할 때 성격과 채우는 법(_color · _luckyItem 에 있는 것만 권한다)
const elemLack = [
  '새로 시작하는 게 망설여져요. 초록색이나 초록 화분으로 채워 봐요.',
  '속마음을 잘 안 꺼내요. 빨간색이나 향초로 채워 봐요.',
  '마음이 자주 흔들려요. 노란색이나 도자기 컵으로 채워 봐요.',
  '맺고 끊는 게 어려워요. 흰색이나 은반지로 채워 봐요.',
  '쉬어 가는 걸 자꾸 잊어요. 남색이나 텀블러로 채워 봐요.',
];

/// 일간별 성격: (무엇 같은 사람, 설명). 갑·을·병… 순서
const dayMaster = [
  ('큰 나무', '곧고 듬직한 리더 타입. 한번 정하면 쭉 밀고 나가요.'),
  ('꽃과 덩굴', '부드럽지만 끈질긴 적응력 만렙. 사람 사이를 잘 엮어요.'),
  ('태양', '밝고 시원시원, 어디서든 분위기 메이커예요.'),
  ('촛불', '따뜻하고 섬세해요. 한 사람을 오래 비춰주는 다정함이 있어요.'),
  ('큰 산', '믿음직하고 묵직해요. 주변이 기대고 싶어 하는 사람.'),
  ('논밭', '실속 있고 꼼꼼해요. 무엇이든 키워내는 살림꾼.'),
  ('바위와 쇠', '의리 있고 결단력이 강해요. 아닌 건 아니라고 말해요.'),
  ('보석', '깔끔하고 감각적이에요. 디테일과 자존심이 반짝여요.'),
  ('바다', '생각이 넓고 자유로워요. 아이디어가 끝없이 흘러요.'),
  ('이슬비', '조용하지만 깊어요. 눈치와 직감이 뛰어나요.'),
];

// ───────────── 분야별·기간별 운세 ─────────────

/// 절기 기준 월주(월운)
Pillar monthPillar(DateTime d) =>
    Pillar.parse(Solar.fromYmd(d.year, d.month, d.day).getLunar().getEightChar().getMonth());

/// 입춘 기준 년주(세운). 6월 1일이면 확실히 입춘 뒤.
Pillar yearPillar(int year) =>
    Pillar.parse(Solar.fromYmd(year, 6, 1).getLunar().getEightChar().getYear());

enum Area {
  money('재물'),
  love('애정'),
  work('직장·학업'),
  health('건강'),
  people('대인관계');

  const Area(this.ko);
  final String ko;
}

class AreaFortune {
  final Area area;
  final int score;
  final String summary, text;
  AreaFortune(this.area, this.score, this.summary, this.text);
}

class PeriodFortune {
  final String periodLabel;
  final Pillar pillar;
  final String tenGod;
  final int total;
  final List<AreaFortune> areas; // Area.values 순서
  final List<String> lucky; // [음식, 물건]
  final String caution;
  final bool clash, harmony;
  PeriodFortune(this.periodLabel, this.pillar, this.tenGod, this.total, this.areas, this.lucky,
      this.caution, this.clash, this.harmony);
  AreaFortune operator [](Area a) => areas[a.index];
}

/// 오행별 몸 부위(건강 팁용)
const elemOrgan = ['간·눈', '심장·혈액순환', '위장·소화', '폐·피부', '신장·방광'];

/// 도화 지지: 삼합 그룹(지지 % 4)별 子卯午酉
int peachOf(int zhi) => const [9, 6, 3, 0][zhi % 4];

bool isClash(int a, int b) => (a - b).abs() == 6;
bool isHarmony(int a, int b) => _harmony[a] == b;

/// 분야별 천간 십신 기본점 [비겁, 식상, 재성, 관성, 인성]
const areaBase = {
  Area.money: [55, 74, 84, 64, 62],
  Area.work: [62, 60, 70, 84, 80],
  Area.health: [70, 70, 70, 64, 75], // 관성 피로 -6, 인성 회복 +5
  Area.people: [84, 76, 66, 66, 70],
};
const loveBaseFemale = [60, 52, 66, 86, 66];
const loveBaseMale = [52, 70, 86, 62, 64];

List<int> _core(Area a, bool male) => switch (a) {
      Area.money => [2],
      Area.love => [male ? 2 : 3],
      Area.work => [3, 4],
      Area.health => [4],
      Area.people => [0],
    };

int _mix(int x) {
  x = (x ^ (x >> 7)) * 0x2545F491 & 0x7fffffff;
  return (x ^ (x >> 11)) & 0x7fffffff;
}

/// 기간 기둥 [p] 하나에 대한 운세. [seed] 는 날짜·기간 종류로 만든 값(같으면 같은 결과).
PeriodFortune fortuneFor(Saju s, bool male, Pillar p, String label, int seed) {
  final g = tenGodGroup(s.me, p.gan);
  final gz = (zhiElem(p.zhi) - ganElem(s.me) + 5) % 5;
  final clash = isClash(s.day.zhi, p.zhi);
  final harmony = isHarmony(s.day.zhi, p.zhi);
  final weak = s.weakElem, strong = s.strongElem;
  final peach = peachOf(s.pillars[0]!.zhi) == p.zhi || peachOf(s.day.zhi) == p.zhi;
  final key = seed * 131 + s.me * 13 + s.day.zhi;

  final areas = [
    for (final a in Area.values)
      () {
        var v = a == Area.love ? (male ? loveBaseMale : loveBaseFemale)[g] : areaBase[a]![g];
        if (_core(a, male).contains(gz)) v += 5;
        if (a == Area.love && peach) v += 12;
        if (a == Area.health) {
          if (ganElem(p.gan) == weak) v += 10;
          if (ganElem(p.gan) == strong) v -= 8;
        }
        v += (harmony ? 10 : 0) - (clash ? 12 : 0) + _mix(key * 7 + a.index) % 11 - 5;
        final score = v.clamp(30, 99);
        final tier = score >= 75 ? 0 : score >= 55 ? 1 : 2;
        var text = switch (a) {
          Area.money => _moneyText[g],
          Area.love => (male ? _loveMale : _loveFemale)[g],
          Area.work => _workText[g],
          Area.health => '${_healthText[g]} 부족한 기운 쪽인 ${elemOrgan[weak]} 건강을 챙겨 주세요.',
          Area.people => _peopleText[g],
        };
        if (a == Area.love && peach) text += ' 도화 기운이 들어와 매력이 돋보여요.';
        // 문구는 십신으로 고르고 점수엔 합·충이 더해져서, 둘이 어긋나면 이유를 덧붙인다
        final base = a == Area.love ? (male ? loveBaseMale : loveBaseFemale)[g] : areaBase[a]![g];
        final tone = base >= 75 ? 0 : base >= 55 ? 1 : 2;
        if (tier > tone) {
          text += clash ? ' 다만 나와 부딪히는 기운이라 기대보다 더디게 풀려요.' : ' 다만 기운이 조금 약해서 욕심은 덜어 두는 게 좋아요.';
        } else if (tier < tone && harmony) {
          text += ' 나와 손잡는 기운이라 생각보다 수월하게 풀려요.';
        }
        return AreaFortune(a, score, _summary[a.index][tier], text);
      }()
  ];
  final sc = [for (final a in areas) a.score];
  final total = (0.22 * (sc[0] + sc[1] + sc[2]) + 0.17 * (sc[3] + sc[4])).round();
  final r = _mix(key);
  return PeriodFortune(
    label,
    p,
    tenGodName(s.me, p.gan),
    total,
    areas,
    [_luckyFood[weak][r % 4], _luckyItem[weak][(r ~/ 4) % 3]],
    _caution[strong][(r ~/ 12) % 3],
    clash,
    harmony,
  );
}

PeriodFortune dayFortune(Saju s, bool male, DateTime d) => fortuneFor(
    s, male, todayPillar(d), '${d.month}월 ${d.day}일', (d.year * 372 + d.month * 31 + d.day) * 3);

PeriodFortune monthFortune(Saju s, bool male, DateTime d) =>
    fortuneFor(s, male, monthPillar(d), '${d.year}년 ${d.month}월', (d.year * 12 + d.month) * 3 + 1);

PeriodFortune yearFortune(Saju s, bool male, int year) =>
    fortuneFor(s, male, yearPillar(year), '$year년', year * 3 + 2);

/// 달력용 하루 총운 = dayFortune(...).total
int dayScore(Saju s, bool male, DateTime d) => dayFortune(s, male, d).total;

/// [높음, 보통, 낮음] 한 줄 요약, Area 순서
const _summary = [
  ['돈 들어올 길이 열려 있어요.', '들어오는 만큼 나가요.', '지갑을 꼭 닫아 두는 게 좋아요.'],
  ['마음이 통해서 설레요.', '잔잔하고 편안해요.', '서운함은 말로 풀어야 하는 때예요.'],
  ['애쓴 만큼 인정받아요.', '맡은 일을 차근차근 해내면 충분해요.', '실수가 없는지 한 번 더 봐요.'],
  ['몸도 마음도 가벼워요.', '크게 무리하지 않으면 괜찮아요.', '푹 쉬는 게 제일이에요.'],
  ['좋은 사람이 곁으로 모여요.', '평소처럼 지내면 무난해요.', '말 한마디를 조심하면 지나가요.'],
];

const _moneyText = [
  '친구·동료와 함께 쓰는 돈이 늘기 쉬워요. 돈 거래나 보증은 피하고 더치페이가 마음 편해요.',
  '재능과 아이디어가 돈으로 이어지는 흐름이에요. 부업이나 중고 판매에 작은 기회가 있어요.',
  '재물운이 반짝이는 때예요. 다만 충동구매는 장바구니에 하루 묵혀 두세요.',
  '고정 지출과 세금을 점검하기 좋아요. 큰 결제는 한 번 더 따져 봐요.',
  '돈보다 정보와 문서가 먼저 들어와요. 계약서와 공부가 나중에 돈이 돼요.',
];
const _loveFemale = [
  '친구 같은 편안함이 매력이 돼요. 경쟁자가 보이면 조급해하지 말고 내 페이스대로 가요.',
  '하고 싶은 말이 많아지는 때예요. 상대를 바꾸려 하기보다 칭찬을 먼저 건네 봐요.',
  '데이트 비용이나 선물처럼 챙길 일이 늘어요. 작은 정성이 마음을 움직여요.',
  '연인의 별이 빛나는 때예요. 새로운 인연도, 지금 사이도 한층 가까워져요.',
  '조용히 챙겨 주는 사람이 곁에 있어요. 고맙다고 말해 봐요.',
];
const _loveMale = [
  '친구들과 어울리느라 연인에게 소홀해지기 쉬워요. 연락 한 통을 먼저 챙겨요.',
  '표현할수록 사랑받는 때예요. 재치 있는 말과 마음을 담은 메시지가 잘 통해요.',
  '연인의 별이 빛나는 때예요. 설레는 만남이나 데이트 운이 좋아요.',
  '책임감 있는 모습이 매력이 돼요. 진지하게 이야기하면 더 단단해져요.',
  '보살핌을 받는 흐름이에요. 받은 만큼 표현하면 사이가 더 따뜻해져요.',
];
const _workText = [
  '동료와 손발이 잘 맞아요. 다만 공을 나눌 때는 서운하지 않게 분명히 해요.',
  '아이디어는 넘치지만 윗사람과 부딪히기 쉬워요. 의견은 부드럽게 꺼내요.',
  '성과가 결과물로 보이는 때예요. 일정 관리를 잘하면 보상이 따라와요.',
  '평가나 승진, 시험에서 인정받아요. 마감과 규칙을 꼭 지켜요.',
  '공부와 자격증, 문서 일에 운이 따라요. 배운 게 쏙쏙 머리에 들어와요.',
];
const _healthText = [
  '기운이 넘쳐서 무리하기 쉬워요. 운동은 즐겁게, 적당히 해요.',
  '활동량이 많아 에너지가 빨리 닳아요. 틈틈이 물을 마셔요.',
  '바쁘게 움직이다 끼니를 놓치기 쉬워요. 식사 시간을 지켜요.',
  '긴장과 피로가 쌓이기 쉬워요. 스트레칭하고 일찍 자요.',
  '몸이 회복되는 흐름이에요. 푹 자고 따뜻한 차 한 잔으로 쉬어 가요.',
];
const _peopleText = [
  '친구와 동료가 든든한 힘이 돼요. 함께하면 일이 술술 풀려요.',
  '말재주가 빛나서 어디서든 분위기 메이커가 돼요. 농담의 선만 지켜요.',
  '실속 있는 만남이 늘어요. 다만 계산적으로 보이지 않게 마음을 먼저 써요.',
  '윗사람과의 관계가 중요한 때예요. 예의를 지키면 든든한 지원군이 생겨요.',
  '도와주는 어른이나 선배가 나타나요. 고민을 털어놓으면 길이 보여요.',
];

const _luckyFood = [
  ['샐러드', '녹차', '시금치나물', '청포도'],
  ['토마토', '딸기', '떡볶이', '따뜻한 커피'],
  ['고구마', '단호박죽', '꿀떡', '된장찌개'],
  ['배', '우유', '두부', '흰쌀밥'],
  ['미역국', '블루베리', '검은콩', '따뜻한 보리차'],
];
const _luckyItem = [
  ['초록 화분', '나무 연필', '식물 무늬 손수건'],
  ['빨간 소품', '향초', '선글라스'],
  ['노란 손수건', '도자기 컵', '다이어리'],
  ['은반지', '흰 셔츠', '금속 키링'],
  ['텀블러', '남색 양말', '유리컵'],
];
const _caution = [
  ['무리한 고집', '성급한 새 시작', '남 일에 참견하기'],
  ['욱하는 말', '카페인 과다', '밤늦은 SNS'],
  ['과식', '할 일 미루기', '걱정 쌓아 두기'],
  ['날 선 말투', '지나친 완벽주의', '날카로운 물건'],
  ['늦잠', '생각만 많이 하기', '차가운 음식 과식'],
];

// ───────────── 궁합 ─────────────

/// 관계마다 사주에서 보는 별과 자리가 다르다.
enum Relation {
  lover('애인'),
  friend('친구'),
  coworker('직장 동료');

  final String ko;
  const Relation(this.ko);
}

class Compat {
  final int score;

  /// 공유하고 싶어지는 별명. 일간 관계로 정하고, 점수가 낮으면(60 미만) 솔직하게 바꾼다
  final String title;

  /// (무엇을 봤는지, 풀이). 첫 줄이 가장 중요한 풀이.
  final List<(String, String)> parts;
  Compat(this.score, this.title, this.parts);
  List<String> get lines => [for (final (_, text) in parts) text];
}

/// 일간 풀이. 순서는 십신 0 비겁, 1 식상, 2 재성, 3 관성, 4 인성, 5 천간합
const _compatText = {
  Relation.lover: [
    '닮은 점이 많아 친구처럼 편한 연인이에요. 고집도 닮아서 싸우면 오래가요.',
    '내가 더 챙겨 주게 되는 사이예요. 받는 사람이 자주 표현해야 오래가요.',
    '내가 이끌려고 하면 상대가 답답해해요. 정하기 전에 한 번 더 물어봐요.',
    '상대 말이 세게 들릴 때가 있어요. 서운하면 쌓아 두지 말고 바로 말해요.',
    '상대가 나를 아껴 주는 사이예요. 고마움을 자주 말해요.',
    '만나면 자석처럼 끌려요. 사주에서 짝으로 치는 사이예요.',
  ],
  Relation.friend: [
    '사주에서 친구 별에 해당해요. 말하지 않아도 잘 통해요.',
    '내가 웃겨 주고 챙겨 주는 쪽이에요. 같이 놀 때 제일 즐거워요.',
    '내 뜻대로 정하기 쉬운 사이예요. 약속은 번갈아 정해요.',
    '친구 말이 잔소리처럼 들릴 때가 있어요. 농담이 세지지 않게 조심해요.',
    '힘들 때 찾게 되는 친구예요. 내 얘기를 잘 들어 줘요.',
    '만나자마자 친해지는 사이예요. 둘이 있으면 시간이 금방 가요.',
  ],
  Relation.coworker: [
    '실력이 비슷해 든든하지만 경쟁도 생겨요. 맡을 일을 먼저 나눠요.',
    '내가 알려 주고 이끌어 주는 쪽이에요. 상대가 내 아이디어를 잘 살려 줘요.',
    '내가 일을 맡기고 챙기는 쪽이에요. 부탁할 땐 기한을 분명히 말해요.',
    '나를 긴장하게 만드는 사람이에요. 까다로운 만큼 배우는 것도 많아요.',
    '막힐 때 도와주는 사람이에요. 모르는 건 먼저 물어봐요.',
    '손발이 척척 맞아요. 같이 맡은 일이 빨리 끝나요.',
  ],
};

/// 일간 점수: [같은 오행(비겁), 상생(식상·인성), 상극(재성·관성), 천간합]
/// 친구 = 비겁이 친구 별 · 동료 = 돕는 인성·식상이 으뜸, 재성·관성은 일의 별이라 감점 없음, 비겁은 경쟁
const _compatGan = {
  Relation.lover: [4, 10, -8, 18],
  Relation.friend: [14, 10, -8, 12],
  Relation.coworker: [-4, 14, 0, 12],
};

/// 자리 점수(합이면 +, 충이면 −): [자리(애인·친구 일지, 동료 월지), 띠]
const _compatZhi = {
  Relation.lover: [14, 5], // 일지 = 배우자 자리
  Relation.friend: [6, 12], // 년지 = 바깥에서 어울리는 자리
  Relation.coworker: [12, 5], // 월지 = 사회·일 자리
};

/// 자리 풀이: [합, 충, 무난]
const _compatPlace = {
  Relation.lover: [
    '배우자 자리끼리 손을 잡아요. 같이 지낼수록 편해져요.',
    '배우자 자리끼리 부딪혀요. 생활 습관이 달라서 혼자 있는 시간도 필요해요.',
    '같이 지내기에 무난해요. 작은 습관부터 맞춰 가요.',
  ],
  Relation.friend: [
    '속 얘기를 나눌수록 편해져요.',
    '오래 붙어 있으면 부딪혀요. 여행 계획은 미리 맞춰요.',
    '적당한 거리가 편한 사이예요.',
  ],
  Relation.coworker: [
    '일하는 방식이 잘 맞아요. 회의가 금방 끝나요.',
    '일하는 방식이 달라요. 시작하기 전에 순서를 정해요.',
    '일하는 방식은 무난하게 맞아요.',
  ],
};

/// 별명: [같은 오행, 상생, 상극, 천간합, 60점 미만]. 두 사람을 바꿔 봐도 같다
const _compatTitle = {
  Relation.lover: ['닮은꼴 커플', '아낌없이 주는 커플', '밀당 커플', '자석 커플', '티격태격 커플'],
  Relation.friend: ['영혼의 단짝', '챙겨 주는 단짝', '할 말 하는 단짝', '수다 폭발 단짝', '티격태격 단짝'],
  Relation.coworker: ['선의의 라이벌', '끌어 주는 콤비', '빈틈없는 콤비', '손발 척척 콤비', '서로 배우는 콤비'],
};

/// 두 사람을 바꿔 봐도 점수는 같다.
Compat compat(Saju me, Saju other, Relation rel, {required bool male, required bool otherMale}) {
  var v = 60;
  final parts = <(String, String)>[];

  // 1. 일간끼리: 상대가 나에게 어떤 별인지
  final a = me.me, b = other.me, g = tenGodGroup(a, b);
  final hap = (a - b).abs() == 5;
  final ctrl = g == 2 || g == 3;
  final gan = _compatGan[rel]!;
  var text = _compatText[rel]![hap ? 5 : g];
  var title = _compatTitle[rel]![hap ? 3 : ctrl ? 2 : g == 0 ? 0 : 1];
  if (hap) {
    v += gan[3];
  } else if (rel == Relation.lover && ctrl) {
    // 배우자 별: 남자는 재성(2), 여자는 관성(3). 동성이면 정해진 별이 없어 더하지도 빼지도 않는다
    if (male != otherMale) {
      final spouse = g == (male ? 2 : 3);
      v += spouse ? 12 : gan[2];
      if (spouse) {
        text = '내 사주에서 연인 별에 해당하는 사람이에요. 서로 끌리기 쉬워요.';
        title = '심쿵 커플';
      }
    }
  } else {
    v += gan[ctrl ? 2 : g == 0 ? 0 : 1];
  }
  parts.add(('타고난 기운 · 나 ${elemKo[ganElem(a)]}, 상대 ${elemKo[ganElem(b)]}', text));

  // 2. 자리: 애인·친구는 태어난 날, 동료는 태어난 달
  final at = rel == Relation.coworker ? 1 : 2;
  final x = me.pillars[at]!.zhi, y = other.pillars[at]!.zhi;
  final [place, year] = _compatZhi[rel]!;
  final how = isHarmony(x, y) ? 0 : isClash(x, y) ? 1 : 2;
  v += [place, -place, 0][how];
  final placePart = (at == 1 ? '일하는 자리 · 태어난 달' : '함께 지내기 · 태어난 날', _compatPlace[rel]![how]);

  // 3. 띠: 삼합·충
  final p = me.pillars[0]!.zhi, q = other.pillars[0]!.zhi;
  final team = p != q && p % 4 == q % 4, clash = isClash(p, q);
  v += team ? year : clash ? -year : 0;
  final yearPart = (
    '띠 · ${ddi[p]}띠와 ${ddi[q]}띠',
    team
        ? '한 팀처럼 잘 뭉치는 띠예요.'
        : clash
        ? '의견이 갈리기 쉬운 띠예요. 부딪히면 잠깐 쉬어 가요.'
        : '무난하게 어울리는 띠예요.',
  );
  parts.addAll(rel == Relation.friend ? [yearPart, placePart] : [placePart, yearPart]);

  // 4. 애인만 도화를 본다
  final d1 = me.day.zhi, d2 = other.day.zhi;
  if (rel == Relation.lover && (peachOf(d1) == d2 || peachOf(d2) == d1)) {
    v += 4;
    parts.add(('매력', '자꾸 눈길이 가는 기운이 있어요.'));
  }

  // 5. 상대가 내 부족한 오행을 2개 이상 가지면 채워준다고 본다. 한쪽 +4, 서로면 +8.
  final give = other.elemCount[me.weakElem] >= 2, take = me.elemCount[other.weakElem] >= 2;
  if (give) v += 4;
  if (take) v += 4;
  if (give || take) {
    parts.add((
      '채워 주는 기운',
      give && take
          ? '서로 부족한 기운을 채워 줘요.'
          : give
          ? '나에게 부족한 ${elemKo[me.weakElem]} 기운을 상대가 채워 줘요.'
          : '상대에게 부족한 ${elemKo[other.weakElem]} 기운을 내가 채워 줘요.',
    ));
  }
  if (v < 60) title = _compatTitle[rel]!.last;
  return Compat(v.clamp(30, 99), title, parts);
}
