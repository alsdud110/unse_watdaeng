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
    final e = _eightChar(p);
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

  /// 행운 기운(억부 용신): 신강이면 식상·재성·관성, 신약이면 비겁·인성 가운데 가장 약한 무리의 오행
  int get luckyElem {
    final w = groupPower(this);
    final strong = w[0] + w[4] >= w[1] + w[2] + w[3];
    final g = [for (var g = 0; g < 5; g++) if (helps(strong, g)) g].reduce((a, b) => w[b] < w[a] ? b : a);
    return (ganElem(me) + g) % 5;
  }

  /// 가장 많은 오행 = 넘치는 기운
  int get strongElem {
    final c = elemCount;
    return c.indexOf(c.reduce((a, b) => a > b ? a : b));
  }
}

EightChar _eightChar(Profile p) {
  // shortcut: 서울 경도 기준 30분 보정만 함(출생지·서머타임 보정 없음). 정밀도 요구 시 출생지 입력 추가.
  final t = p.timeKnown ? p.birth.subtract(const Duration(minutes: 30)) : p.birth.copyWith(hour: 12);
  return Solar.fromYmdHms(t.year, t.month, t.day, t.hour, t.minute, 0).getLunar().getEightChar();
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
  final w = s.luckyElem;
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

/// 오행이 부족할 때 성격
const elemLack = [
  '새로 시작하는 게 망설여져요.',
  '속마음을 잘 안 꺼내요.',
  '마음이 자주 흔들려요.',
  '맺고 끊는 게 어려워요.',
  '쉬어 가는 걸 자꾸 잊어요.',
];

/// 행운 기운을 채우는 법(_color · _luckyItem 에 있는 것만 권한다)
const elemNeed = [
  '나무 기운이 내 균형을 잡아 줘요. 초록색이나 초록 화분을 가까이 해 봐요.',
  '불 기운이 내 균형을 잡아 줘요. 빨간색이나 향초를 가까이 해 봐요.',
  '흙 기운이 내 균형을 잡아 줘요. 노란색이나 도자기 컵을 가까이 해 봐요.',
  '금 기운이 내 균형을 잡아 줘요. 흰색이나 은반지를 가까이 해 봐요.',
  '물 기운이 내 균형을 잡아 줘요. 남색이나 텀블러를 가까이 해 봐요.',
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
    [_luckyFood[s.luckyElem][r % 4], _luckyItem[s.luckyElem][(r ~/ 4) % 3]],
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

// ───────────── 평생 사주풀이 ─────────────

/// 지장간(지지 속 숨은 천간). 첫 번째가 본기. 子丑寅… 순서
const hiddenGan = [
  [9], [5, 9, 7], [0, 2, 4], [1], [4, 1, 9], [2, 6, 4],
  [3, 5], [5, 3, 1], [6, 8, 4], [7], [4, 7, 3], [8, 0],
];

/// 오행 [elem] 이 일간 [me] 에게 무슨 십신 무리인지(0 비겁 … 4 인성)
int elemGroup(int me, int elem) => (elem - ganElem(me) + 5) % 5;

/// 십신 무리를 쉬운 말로
const groupPlain = ['나와 같은 기운', '내가 만드는 기운', '내가 다루는 기운', '나를 다잡는 기운', '나를 돕는 기운'];

/// 십신 무리별 세기. 겉 천간 1, 지지 본기 1, 나머지 지장간 0.3, 태어난 달 지지(월령)는 2배.
/// 일간 자신은 세지 않는다.
List<double> groupPower(Saju s) {
  final w = List.filled(5, 0.0);
  for (final (i, p) in s.pillars.indexed) {
    if (p == null) continue;
    if (i != 2) w[tenGodGroup(s.me, p.gan)] += 1;
    final month = i == 1 ? 2.0 : 1.0;
    for (final (k, g) in hiddenGan[p.zhi].indexed) {
      w[tenGodGroup(s.me, g)] += (k == 0 ? 1.0 : 0.3) * month;
    }
  }
  return w;
}

/// 신강: 나를 돕는 쪽(비겁·인성)이 힘을 빼는 쪽(식상·재성·관성)보다 크거나 같다
bool isStrong(Saju s) {
  final w = groupPower(s);
  return w[0] + w[4] >= w[1] + w[2] + w[3];
}

/// 억부: 신강이면 힘을 빼 주는 식상·재성·관성이, 신약이면 받쳐 주는 비겁·인성이 좋은 기운
bool helps(bool strong, int group) => strong ? group >= 1 && group <= 3 : group == 0 || group == 4;

class Nature {
  final String title, text, jobs, caution, why;
  const Nature(this.title, this.text, this.jobs, this.caution, this.why);
}

/// [가장 센 무리][신강 0 / 신약 1] → (제목, 설명, 맞는 일, 조심)
const _nature = [
  [
    ('내 길을 가는 주인공형', '남이 정한 길보다 내가 고른 길에서 힘이 나요. 한번 마음먹으면 끝까지 가고, 주변 사람도 같이 끌고 가요.', '창업 · 프리랜서 · 영업 · 운동', '혼자 다 하려다 지치기 쉬워요'),
    ('같이 할 때 빛나는 팀플레이형', '혼자보다 마음 맞는 사람과 함께할 때 실력이 두 배로 나와요. 사람을 모으고 분위기를 맞추는 데 재주가 있어요.', '팀 프로젝트 · 서비스 · 코칭 · 모임 운영', '남 눈치 보다 내 몫을 놓치기 쉬워요'),
  ],
  [
    ('말과 손끝으로 표현하는 크리에이터형', '머릿속 생각을 말·글·손으로 꺼낼 때 살아나요. 재미있는 걸 만들어 사람들 반응을 보는 게 큰 힘이 돼요.', '콘텐츠 제작 · 디자인 · 요리 · 강의', '하고 싶은 말을 참기 어려워요'),
    ('재주 많은 아이디어 뱅크형', '아이디어가 끝없이 떠오르고 손재주도 좋아요. 다만 체력이 아이디어를 못 따라갈 때가 있어서 하나씩 골라 끝내는 게 중요해요.', '기획 · 작가 · 마케팅 · 연구', '벌여 놓고 마무리가 약해지기 쉬워요'),
  ],
  [
    ('기회를 알아보는 실속형', '돈 되는 길과 사람 마음을 빨리 읽어요. 계획을 세우면 숫자로 따져 보고 실제로 굴려 보는 힘이 있어요.', '사업 · 투자 · 유통 · 영업 기획', '결과만 보다 과정을 서두르기 쉬워요'),
    ('꼼꼼하게 챙기는 살림꾼형', '큰돈을 쫓기보다 새는 돈을 막는 데 강해요. 욕심을 낼수록 힘이 빠지니 내 몫을 정해 두면 오히려 더 모여요.', '회계 · 재무 · 구매 · 매장 관리', '일을 너무 많이 떠안기 쉬워요'),
  ],
  [
    ('믿고 맡기는 책임감형', '약속과 규칙을 지키고, 맡은 일은 끝까지 해내요. 조직 안에서 자리를 잡고 인정받을 때 가장 빛나요.', '공무원 · 관리직 · 법 · 의료', '스스로를 너무 몰아붙이기 쉬워요'),
    ('부담 속에서 단단해지는 노력형', '해야 할 일이 많을수록 압박을 느끼지만, 그걸 버티면서 실력이 쌓여요. 늦게 피는 대신 오래 가는 사람이에요.', '전문 자격 · 연구 · 안전 · 품질 관리', '걱정을 혼자 끌어안기 쉬워요'),
  ],
  [
    ('깊이 파고드는 공부형', '배우고 이해하는 데서 기쁨을 느껴요. 한 분야를 오래 파서 누구보다 잘 아는 사람이 되는 길이 잘 맞아요.', '연구 · 교육 · 상담 · 출판', '생각만 하다 시작이 늦어지기 쉬워요'),
    ('따뜻하게 품어 주는 조언가형', '다른 사람 이야기를 잘 들어 주고 필요한 말을 건네요. 내가 아는 걸 나눌 때 사람도 기회도 모여요.', '상담 · 교육 · 간호 · 인사', '남을 챙기다 내 일이 밀리기 쉬워요'),
  ],
];

/// 타고난 성향: 가장 센 십신 무리 × 버틸 힘.
/// 가장 센 게 비겁·인성이면 신강·신약으로, 식상·재성·관성이면 비겁+인성이 그 기운 하나를 감당하는지로 나눈다
/// (관인상생·신왕재왕처럼 감당하면 앞쪽, 못 하면 부담이 되는 뒤쪽 풀이).
Nature natureOf(Saju s) {
  final w = groupPower(s);
  final top = w.indexOf(w.reduce((a, b) => a > b ? a : b));
  final own = top == 0 || top == 4;
  final able = own ? isStrong(s) : w[0] + w[4] >= w[top];
  final (title, text, jobs, caution) = _nature[top][able ? 0 : 1];
  final elem = (ganElem(s.me) + top) % 5;
  return Nature(title, text, jobs, caution,
      '숨은 글자까지 세면 ${groupPlain[top]}(${elemKo[elem]})이 가장 많고, '
      '${own ? '내 기운은 ${able ? '센' : '여린'} 편' : '그 기운을 받쳐 줄 힘이 ${able ? '넉넉한' : '모자란'} 편'}이라서 나온 결과예요.');
}

class LoveStyle {
  final String title, text, stars;
  final String? charm;
  final int partnerElem;
  const LoveStyle(this.title, this.text, this.stars, this.charm, this.partnerElem);
}

/// 배우자 자리(일지 본기)의 십신 무리별 연애 모습
const _loveSeat = [
  ('친구 같은 연애형', '연인과 친구처럼 편하게 지낼 때 오래 가요. 대신 내 뜻을 쉽게 굽히지 않아요.'),
  ('표현 넘치는 다정형', '좋아하면 말과 행동으로 다 보여 줘요. 서운한 것도 바로 티가 나요.'),
  ('챙겨 주는 현실형', '기념일과 맛집을 챙기고 같이 미래를 계획해요. 가끔 너무 따지는 것처럼 보일 수 있어요.'),
  ('한 사람만 보는 진지형', '가볍게 만나기보다 오래 갈 사람을 골라요. 대신 시작이 느린 편이에요.'),
  ('기대고 싶은 포근형', '연인에게 마음 편한 쉼터가 되어 주고, 나도 보살핌을 받을 때 행복해요.'),
];

/// 연인 별(여자 관성 · 남자 재성) 개수: 겉 천간 + 지지 본기
const _loveStars = [
  '연인 별이 겉으로 잘 안 보여요. 인연을 기다리기보다 직접 찾아 나설 때 잘 풀려요.',
  '연인 별이 알맞게 있어서 한 사람과 차분히 오래 가는 연애가 잘 맞아요.',
  '연인 별이 많아서 인기가 많아요. 고르다 지치지 않게 내 기준을 먼저 세워 두면 좋아요.',
];

/// 끌리는 사람(연인 별의 오행)
const partnerOf = ['곧고 앞장서는 사람', '밝고 표현 잘하는 사람', '듬직하고 한결같은 사람', '똑 부러지고 분명한 사람', '차분하고 생각 깊은 사람'];

LoveStyle loveOf(Saju s, bool male) {
  final star = male ? 2 : 3;
  var n = 0;
  for (final (i, p) in s.pillars.indexed) {
    if (p == null) continue;
    if (i != 2 && tenGodGroup(s.me, p.gan) == star) n++;
    if (tenGodGroup(s.me, hiddenGan[p.zhi][0]) == star) n++;
  }
  final (title, text) = _loveSeat[tenGodGroup(s.me, hiddenGan[s.day.zhi][0])];
  // 도화: 해·날 지지 기준 도화 글자가 사주 안에 있으면
  final zhis = s.pillars.whereType<Pillar>().map((p) => p.zhi).toSet();
  final charm = zhis.contains(peachOf(s.pillars[0]!.zhi)) || zhis.contains(peachOf(s.day.zhi))
      ? '눈길을 끄는 매력이 사주에 있어서 첫인상만으로 호감을 얻기 쉬워요.'
      : null;
  return LoveStyle(title, text, _loveStars[n == 0 ? 0 : n <= 2 ? 1 : 2], charm, (ganElem(s.me) + star) % 5);
}

class LifeLuck {
  final Pillar pillar;
  final int group; // 대운 천간의 십신 무리
  final int me; // 일간
  final int startYear, endYear, startAge, endAge, score;
  final bool good;
  const LifeLuck(this.pillar, this.group, this.me, this.startYear, this.endYear, this.startAge, this.endAge,
      this.score, this.good);
  String get title => _lifeTitle[group][pillar.gan % 2 == me % 2 ? 0 : 1][good ? 0 : 1];
  String get headline => title.replaceFirst(RegExp(r'때$'), '10년');
  String get text => _lifeText[group][good ? 0 : 1];
}

/// 대운 천간 십신 10가지(무리 × 일간과 음양이 같은가) × 나에게 좋은 기운(억부)인지 → 짧은 이름.
/// 같은 오행 대운 두 개가 이어져도 음양이 달라 이름이 겹치지 않는다.
const _lifeTitle = [
  [['어깨를 나란히 할 동료가 생기는 때', '고집과 고집이 부딪히는 때'], ['경쟁 속에서 힘이 붙는 때', '돈이 새지 않게 지켜야 하는 때']],
  [['좋아하는 일로 즐거운 때', '편안함에 늘어지기 쉬운 때'], ['말과 재주가 빛을 보는 때', '말 한마디를 아껴야 하는 때']],
  [['큰 기회가 굴러오는 때', '큰 욕심을 덜어야 하는 때'], ['꾸준히 모은 게 불어나는 때', '씀씀이를 다잡아야 하는 때']],
  [['도전해서 이름을 알리는 때', '거센 압박을 견뎌 내는 때'], ['자리 잡고 인정받는 때', '책임이 무거워지는 때']],
  [['남다른 공부가 무기가 되는 때', '생각이 많아 망설이는 때'], ['든든한 도움을 받는 때', '기대기보다 홀로 서야 하는 때']],
];

const _lifeText = [
  [
    '혼자 애쓰던 일에 힘을 보태 줄 사람이 나타나요. 친구·동료와 함께 시작하는 일이 잘 풀려요.',
    '비슷한 사람이 많아져 경쟁이 생겨요. 돈 거래나 동업은 한 번 더 따져 보고 내 몫을 분명히 해요.',
  ],
  [
    '하고 싶은 걸 마음껏 펼칠 수 있는 때예요. 만들고 보여 주는 일이 기회와 돈으로 이어져요.',
    '하고 싶은 말과 일이 많아 기운이 새기 쉬워요. 벌인 일을 줄이고 쉬는 시간을 꼭 챙겨요.',
  ],
  [
    '그동안 쌓은 실력이 일과 돈으로 돌아오는 때예요. 새 기회를 잡아도 감당할 힘이 있어요.',
    '돈 들어올 일이 보여도 다 잡으려 하면 지쳐요. 할 수 있는 만큼만 골라 잡는 게 남는 장사예요.',
  ],
  [
    '책임 있는 자리가 주어지고 노력을 인정받아요. 승진이나 합격, 결혼처럼 자리를 잡는 일이 잘 생겨요.',
    '맡는 일과 기대가 커져서 어깨가 무거워요. 버틴 만큼 단단해지니 혼자 끌어안지 말고 나눠요.',
  ],
  [
    '배우고 준비한 것이 쌓여 실력이 되는 때예요. 자격증이나 공부, 윗사람의 도움이 길을 열어 줘요.',
    '생각과 준비만 길어지기 쉬워요. 완벽해질 때를 기다리기보다 작게라도 먼저 시작해요.',
  ],
];

/// 대운 8개(10년씩). 점수 60 + 천간(좋으면 +12, 아니면 −6) + 지지(+8 / −4) + 일지와 합 +6 · 충 −8
List<LifeLuck> lifeLuck(Profile p) {
  final s = Saju.of(p);
  final strong = isStrong(s);
  final born = p.birth.year;
  return [
    for (final d in _eightChar(p).getYun(p.male ? 1 : 0).getDaYunBy(9).skip(1))
      () {
        final pl = Pillar.parse(d.getGanZhi());
        final g = tenGodGroup(s.me, pl.gan);
        final good = helps(strong, g);
        final z = helps(strong, elemGroup(s.me, zhiElem(pl.zhi)));
        final score = 60 +
            (good ? 12 : -6) +
            (z ? 8 : -4) +
            (isHarmony(pl.zhi, s.day.zhi) ? 6 : 0) -
            (isClash(pl.zhi, s.day.zhi) ? 8 : 0);
        return LifeLuck(pl, g, s.me, d.getStartYear(), d.getEndYear(), d.getStartYear() - born,
            d.getEndYear() - born, score, good);
      }(),
  ];
}

// ───────────── 타고난 별(신살) ─────────────

/// 역마 글자: 삼합 그룹(지지 % 4)별 寅亥申巳. 삼재가 시작되는 해의 지지와 같다
int travelOf(int zhi) => const [2, 11, 8, 5][zhi % 4];

/// 화개 글자: 辰丑戌未
int artOf(int zhi) => const [4, 1, 10, 7][zhi % 4];

/// 천을귀인: 일간별 지지 두 개(甲戊庚 丑未 · 乙己 子申 · 丙丁 亥酉 · 辛 寅午 · 壬癸 巳卯)
const nobleOf = [[1, 7], [0, 8], [11, 9], [11, 9], [1, 7], [0, 8], [1, 7], [2, 6], [5, 3], [5, 3]];

const starInfo = [
  ('이동 별', '한곳에 머물기보다 움직일 때 운이 열려요. 여행·출장·이사·해외와 인연이 깊어요.'),
  ('인기 별', '사람들 눈에 잘 띄고 호감을 얻기 쉬워요. 꾸미고 보여 주는 일에서 빛나요.'),
  ('몰입 별', '혼자 깊이 파고드는 힘이 있어요. 공부·예술처럼 오래 붙잡는 일과 잘 맞아요.'),
  ('도움 별', '어려울 때 손 내밀어 주는 사람이 꼭 나타나요. 혼자 끙끙대지 말고 먼저 물어봐요.'),
];

/// 사주에 있는 별 번호(starInfo 순서). 역마·도화·화개는 해·날 지지 기준, 그 글자가 다른 기둥에 있으면.
List<int> starsOf(Saju s) {
  final ps = s.pillars;
  bool has(int Function(int) target) => [0, 2].any((i) {
        final t = target(ps[i]!.zhi);
        return [for (final (j, p) in ps.indexed) if (j != i && p != null) p.zhi].contains(t);
      });
  final zhis = ps.whereType<Pillar>().map((p) => p.zhi);
  return [
    if (has(travelOf)) 0,
    if (has(peachOf)) 1,
    if (has(artOf)) 2,
    if (nobleOf[s.me].any(zhis.contains)) 3,
  ];
}

// ───────────── 미래의 짝 ─────────────

class Mate {
  final List<String> jobs, mood;
  final String dating;
  final List<int> years; // 인연이 들어오는 해
  const Mate(this.jobs, this.mood, this.dating, this.years);
}

/// 연인 별 오행별 하는 일 · 분위기
const _mateJobs = [['교육', '기획', '디자인'], ['방송', '마케팅', '요리'], ['건축', '공무원', '부동산'], ['금융', '의료', 'IT'], ['연구', '무역', '상담']];
const _mateMood = [['곧은', '앞장서는'], ['밝은', '표현 잘하는'], ['듬직한', '한결같은'], ['똑 부러지는', '분명한'], ['차분한', '생각 깊은']];

/// 배우자 자리(일지 본기) 십신 무리별 연애할 때 모습
const _mateDating = ['친구 같은 연애', '다정한 연애', '계획하는 연애', '믿음직한 연애', '기대어 쉬는 연애'];

/// 미래의 짝. 인연이 들어오는 해 = [from]년부터 10년 안에 세운 천간이 연인 별이거나,
/// 세운 지지가 도화(해·날 기준)거나 일지와 합인 해, 앞에서 3개.
Mate mateOf(Saju s, bool male, int from) {
  final star = male ? 2 : 3;
  final elem = (ganElem(s.me) + star) % 5;
  final peach = {peachOf(s.pillars[0]!.zhi), peachOf(s.day.zhi)};
  final years = [
    for (var y = from; y < from + 10; y++)
      if (tenGodGroup(s.me, yearPillar(y).gan) == star ||
          peach.contains(yearPillar(y).zhi) ||
          isHarmony(s.day.zhi, yearPillar(y).zhi))
        y,
  ].take(3).toList();
  return Mate(_mateJobs[elem], _mateMood[elem], _mateDating[tenGodGroup(s.me, hiddenGan[s.day.zhi][0])], years);
}

// ───────────── 앞으로 5년 · 삼재 ─────────────

/// 삼재: 띠(해 지지)의 역마 글자 해부터 3년. 0 들어오는 해, 1 한가운데, 2 나가는 해. 아니면 null
int? samjaeOf(int birthZhi, int yearZhi) {
  final k = (yearZhi - travelOf(birthZhi) + 12) % 12;
  return k < 3 ? k : null;
}

const _samjaeText = ['삼재가 들어오는 해, 큰 시작은 미뤄요', '삼재 한가운데, 하던 일을 지켜요', '삼재가 나가는 해, 마무리를 잘해요'];

class YearNote {
  final int year, score;
  final String title;
  final int? samjae;
  final bool clash;
  const YearNote(this.year, this.score, this.title, this.samjae, this.clash);
}

/// [from]년부터 5년. 제목 우선순위: 일지와 충 → 삼재 → 일지와 합 → 가장 좋은·약한 분야
List<YearNote> nextYears(Saju s, bool male, int from) => [
      for (var y = from; y < from + 5; y++)
        () {
          final f = yearFortune(s, male, y);
          final sj = samjaeOf(s.pillars[0]!.zhi, f.pillar.zhi);
          final best = f.areas.reduce((a, b) => b.score > a.score ? b : a);
          final worst = f.areas.reduce((a, b) => b.score < a.score ? b : a);
          final title = f.clash
              ? '크게 부딪히는 해, 이사·계약은 한 번 더 확인해요'
              : sj != null
                  ? _samjaeText[sj]
                  : f.harmony
                      ? '손잡는 기운, 새 인연과 기회가 오는 해'
                      : f.total >= 70
                          ? '${best.area.ko}운이 밝은 해'
                          : '${best.area.ko}운은 밝고 ${worst.area.ko}운은 조심';
          return YearNote(y, f.total, title, sj, f.clash);
        }(),
    ];

// ───────────── 평생 재물 흐름 ─────────────

const wealthLabel = ['초년', '청년', '중년', '말년'];
const wealthAges = ['19세까지', '20~39세', '40~59세', '60세부터'];
const _wealthRange = [(0, 19), (20, 39), (40, 59), (60, 79)];

/// 시기별 재물 점수 4개. 그 나이를 지나는 10년 흐름 점수에
/// 재성(신강 +10 · 신약 −4)과 식상(신강이면 재물을 낳아 +4)을 더해 나이별로 평균 낸다.
List<int> wealthFlow(Profile p) {
  final s = Saju.of(p);
  final strong = isStrong(s);
  final lucks = lifeLuck(p);
  int at(int age) {
    final l = lucks.firstWhere((l) => age <= l.endAge, orElse: () => lucks.last);
    return l.score + (l.group == 2 ? (strong ? 10 : -4) : 0) + (l.group == 1 && strong ? 4 : 0);
  }
  return [
    for (final (a, b) in _wealthRange)
      ([for (var age = a; age <= b; age++) at(age)].reduce((x, y) => x + y) / (b - a + 1)).round().clamp(30, 99),
  ];
}
