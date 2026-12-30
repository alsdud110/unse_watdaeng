// 운세가 "돌아가는지"가 아니라 "명리 규칙대로 맞게 나오는지" 검증한다.
// 간지는 lunar 패키지와 독립된 계산식(율리우스일·오호둔·연도식)으로 대조한다.
import 'package:flutter_test/flutter_test.dart';
import 'package:unse_watdaeng/saju.dart';

/// 율리우스일(JDN). 2000-01-01 = 2451545
int jdn(DateTime d) {
  final a = (14 - d.month) ~/ 12, y = d.year + 4800 - a, m = d.month + 12 * a - 3;
  return d.day + (153 * m + 2) ~/ 5 + 365 * y + y ~/ 4 - y ~/ 100 + y ~/ 400 - 32045;
}

/// 60갑자 번호(0 = 甲子) → Pillar
Pillar cycle(int i) => Pillar(i % 10, i % 12);

double avg(Iterable<int> xs) => xs.reduce((a, b) => a + b) / xs.length;

final people = [
  for (var y = 1965; y < 2010; y += 4)
    for (final m in [2, 6, 10])
      for (final male in [true, false]) (Saju.of(Profile('a', male, DateTime(y, m, (y * 7 + m) % 27 + 1, 9), true)), male),
];

/// 일지와 합·충이 아니고 도화도 아닌 지지(분야 규칙만 따로 보려고)
int neutralZhi(Saju s, int avoidGz) {
  for (var z = 0; z < 12; z++) {
    if (isClash(s.day.zhi, z) || isHarmony(s.day.zhi, z)) continue;
    if (peachOf(s.pillars[0]!.zhi) == z || peachOf(s.day.zhi) == z) continue;
    if ((zhiElem(z) - ganElem(s.me) + 5) % 5 == avoidGz) continue;
    return z;
  }
  throw StateError('no neutral zhi');
}

/// 사람 s 에게 십신 그룹 g 인 천간을 가진 기둥으로 여러 시드 평균 점수
double areaAvg(Saju s, bool male, int g, Area a, {int? zhi}) {
  final gan = (ganElem(s.me) + g) % 5 * 2 + s.me % 2; // 같은 음양 쪽(비견·식신·편재·편관·편인)
  final z = zhi ?? neutralZhi(s, -1);
  return avg([for (var seed = 0; seed < 40; seed++) fortuneFor(s, male, Pillar(gan, z), '', seed)[a].score]);
}

void main() {
  group('간지 — 외부 계산식과 대조', () {
    test('일진: 율리우스일 공식과 1990~2040년 전부 일치', () {
      for (var d = DateTime(1990); d.year < 2041; d = d.add(const Duration(days: 7))) {
        final want = cycle((jdn(d) + 49) % 60);
        expect(todayPillar(d).hanja, want.hanja, reason: '$d');
      }
      expect(todayPillar(DateTime(2026, 12, 23)).hanja, '辛未');
    });

    test('세운: (연도-4) 공식과 1950~2050년 전부 일치', () {
      for (var y = 1950; y <= 2050; y++) {
        expect(yearPillar(y).hanja, cycle((y - 4) % 60).hanja, reason: '$y');
      }
    });

    test('월운: 오호둔(년간으로 월간 정하기)과 2000~2035년 매달 15일 일치', () {
      for (var y = 2000; y <= 2035; y++) {
        for (var m = 1; m <= 12; m++) {
          final zhi = m % 12; // 15일은 그 달 절기 뒤: 1월 丑 … 12월 子
          final sy = m == 1 ? y - 1 : y; // 1월 15일은 아직 입춘 전 → 전년 기준
          final yearGan = (sy - 4) % 10;
          final gan = ((yearGan % 5) * 2 + 2 + (zhi - 2 + 12) % 12) % 10; // 甲己년 丙寅월 시작
          expect(monthPillar(DateTime(y, m, 15)).hanja, '${ganHanja[gan]}${zhiHanja[zhi]}', reason: '$y-$m');
        }
      }
    });

    test('입춘 전날·당일: 년주가 바뀌는 경계', () {
      expect(Saju.of(Profile('a', true, DateTime(2026, 2, 3, 12), true)).pillars[0]!.hanja, '乙巳');
      expect(Saju.of(Profile('a', true, DateTime(2026, 2, 5, 12), true)).pillars[0]!.hanja, '丙午');
    });
  });

  group('십신·오행 대응표', () {
    test('갑목 일간 기준 십신 10개', () {
      expect([for (var o = 0; o < 10; o++) tenGodName(0, o)],
          ['비견', '겁재', '식신', '상관', '편재', '정재', '편관', '정관', '편인', '정인']);
    });
    test('음간(을목)은 음양이 바뀐다', () {
      expect([for (var o = 0; o < 10; o++) tenGodName(1, o)],
          ['겁재', '비견', '상관', '식신', '정재', '편재', '정관', '편관', '정인', '편인']);
    });
    test('지지 오행: 子亥 수, 寅卯 목, 巳午 화, 申酉 금, 辰戌丑未 토', () {
      expect([for (var z = 0; z < 12; z++) zhiElem(z)], [4, 2, 0, 0, 2, 1, 1, 2, 3, 3, 2, 4]);
    });
    test('육합·충·도화', () {
      const pairs = [(0, 1), (2, 11), (3, 10), (4, 9), (5, 8), (6, 7)]; // 子丑 寅亥 卯戌 辰酉 巳申 午未
      for (final (a, b) in pairs) {
        expect(isHarmony(a, b) && isHarmony(b, a), isTrue);
      }
      for (var z = 0; z < 12; z++) {
        expect(isClash(z, (z + 6) % 12), isTrue);
      }
      // 寅午戌→卯, 申子辰→酉, 巳酉丑→午, 亥卯未→子
      expect([for (final z in [2, 6, 10, 8, 0, 4, 5, 9, 1, 11, 3, 7]) zhiHanja[peachOf(z)]].join(), '卯卯卯酉酉酉午午午子子子');
    });
    test('건강: 목-간, 화-심장, 토-위장, 금-폐, 수-신장', () {
      expect(elemOrgan.map((o) => o.split('·').first), ['간', '심장', '위장', '폐', '신장']);
    });
  });

  group('분야별 운세 — 명리 규칙', () {
    test('재물운: 재성 날이 가장 높고 비겁(군겁쟁재) 날이 가장 낮다', () {
      for (final (s, male) in people) {
        final v = [for (var g = 0; g < 5; g++) areaAvg(s, male, g, Area.money)];
        expect(v.indexOf(v.reduce((a, b) => a > b ? a : b)), 2);
        expect(v.indexOf(v.reduce((a, b) => a < b ? a : b)), 0);
        expect(v[1], greaterThan(v[3])); // 식상생재
      }
    });

    test('애정운: 여자는 관성, 남자는 재성이 연인의 별 / 여자 식상·남자 비겁은 가장 낮다', () {
      for (final (s, male) in people) {
        final v = [for (var g = 0; g < 5; g++) areaAvg(s, male, g, Area.love)];
        final top = v.indexOf(v.reduce((a, b) => a > b ? a : b));
        final low = v.indexOf(v.reduce((a, b) => a < b ? a : b));
        expect(top, male ? 2 : 3);
        expect(low, male ? 0 : 1);
      }
    });

    test('직장·학업운: 관성·인성이 1·2위, 식상(상관견관)이 가장 낮다', () {
      for (final (s, male) in people) {
        final v = [for (var g = 0; g < 5; g++) areaAvg(s, male, g, Area.work)];
        final order = [0, 1, 2, 3, 4]..sort((a, b) => v[b].compareTo(v[a]));
        expect(order.take(2).toSet(), {3, 4});
        expect(order.last, 1);
      }
    });

    test('대인관계운: 비겁(친구·동료) 날이 가장 높다', () {
      for (final (s, male) in people) {
        final v = [for (var g = 0; g < 5; g++) areaAvg(s, male, g, Area.people)];
        expect(v.indexOf(v.reduce((a, b) => a > b ? a : b)), 0);
      }
    });

    test('건강운: 부족한 오행이 들어오는 날 > 넘치는 오행이 들어오는 날', () {
      for (final (s, male) in people) {
        if (s.weakElem == s.strongElem) continue;
        double at(int elem) {
          final g = (elem - ganElem(s.me) + 5) % 5;
          return areaAvg(s, male, g, Area.health);
        }
        expect(at(s.weakElem), greaterThan(at(s.strongElem)));
      }
    });

    test('합·충: 오행이 같은 보통 날보다 일지와 육합이면 정확히 +10, 충이면 정확히 −12 (모든 분야)', () {
      var harmChecked = 0, clashChecked = 0;
      for (final (s, male) in people) {
        bool plain(int z) =>
            !isClash(s.day.zhi, z) && !isHarmony(s.day.zhi, z) && peachOf(s.pillars[0]!.zhi) != z && peachOf(s.day.zhi) != z;
        final gan = (ganElem(s.me) + 2) % 5 * 2 + s.me % 2;
        for (final (z, delta) in [
          ([for (var z = 0; z < 12; z++) z].firstWhere((z) => isHarmony(s.day.zhi, z)), 10),
          ((s.day.zhi + 6) % 12, -12),
        ]) {
          if (peachOf(s.pillars[0]!.zhi) == z || peachOf(s.day.zhi) == z) continue;
          final twins = [for (var o = 0; o < 12; o++) o].where((o) => o != z && zhiElem(o) == zhiElem(z) && plain(o));
          if (twins.isEmpty) continue;
          for (var seed = 0; seed < 5; seed++) {
            final f = fortuneFor(s, male, Pillar(gan, z), '', seed), g = fortuneFor(s, male, Pillar(gan, twins.first), '', seed);
            for (final a in Area.values) {
              expect(f[a].score, (g[a].score + delta).clamp(30, 99), reason: '${a.ko} ${zhiHanja[z]} vs ${zhiHanja[twins.first]}');
            }
          }
          delta > 0 ? harmChecked++ : clashChecked++;
        }
      }
      expect(harmChecked, greaterThan(5));
      expect(clashChecked, greaterThan(5));
    });

    test('도화살: 도화 지지가 들어오면 애정운 +12, 다른 분야는 그대로', () {
      var checked = 0;
      for (final (s, male) in people) {
        final peach = peachOf(s.pillars[0]!.zhi);
        if (isClash(s.day.zhi, peach) || isHarmony(s.day.zhi, peach)) continue;
        // 도화와 오행이 같고(지지 십신 같음) 합·충·도화가 아닌 비교용 지지
        final others = [for (var z = 0; z < 12; z++) z].where((z) =>
            zhiElem(z) == zhiElem(peach) && z != peach && !isClash(s.day.zhi, z) && !isHarmony(s.day.zhi, z) &&
            peachOf(s.day.zhi) != z && peachOf(s.pillars[0]!.zhi) != z);
        if (others.isEmpty) continue;
        final gan = (ganElem(s.me) + 2) % 5 * 2 + s.me % 2; // 재성 날로 고정
        for (var seed = 0; seed < 5; seed++) {
          final p1 = fortuneFor(s, male, Pillar(gan, peach), '', seed), p2 = fortuneFor(s, male, Pillar(gan, others.first), '', seed);
          expect(p1[Area.love].text, contains('도화'));
          expect(p2[Area.love].text, isNot(contains('도화')));
          final want = (p2[Area.love].score + 12).clamp(30, 99);
          // 시드 흔들림이 지지와 무관하게 같으므로 정확히 +12(상한 99)
          expect(p1[Area.love].score, want);
          expect(p1[Area.money].score, p2[Area.money].score);
        }
        checked++;
      }
      expect(checked, greaterThan(5));
    });
  });

  group('풀이 문구와 점수가 서로 맞는지', () {
    test('요약 문구는 점수 구간(75↑ 높음 / 55~74 보통 / 54↓ 낮음)과 일치', () {
      const hi = ['열려 있어요', '설레요', '인정받아요', '가벼워요', '모여요'];
      const lo = ['닫아', '서운함', '한 번 더', '푹 쉬는', '조심하면'];
      for (final (s, male) in people.take(12)) {
        for (var d = 0; d < 120; d++) {
          for (final a in dayFortune(s, male, DateTime(2026, 1, 1).add(Duration(days: d))).areas) {
            final isHi = hi.any(a.summary.contains), isLo = lo.any(a.summary.contains);
            expect(isHi, a.score >= 75, reason: '${a.area.ko} ${a.score} ${a.summary}');
            expect(isLo, a.score <= 54, reason: '${a.area.ko} ${a.score} ${a.summary}');
          }
        }
      }
    });

    test('"좋은 기운" 풀이인데 점수가 보통 이하면 반드시 이유(다만…)를 덧붙인다', () {
      for (final (s, male) in people) {
        for (var d = 0; d < 365; d += 2) {
          final f = dayFortune(s, male, DateTime(2026, 1, 1).add(Duration(days: d)));
          final g = tenGodGroup(s.me, f.pillar.gan);
          for (final a in f.areas) {
            final base = a.area == Area.love ? (male ? loveBaseMale : loveBaseFemale)[g] : areaBase[a.area]![g];
            if (base >= 75 && a.score < 75) expect(a.text, contains('다만'), reason: '${a.area.ko} ${a.score} ${a.text}');
          }
        }
      }
    });

    test('채우면 좋은 기운 풀이가 권하는 색·물건은 행운 색·물건과 같은 오행', () {
      const words = [['초록색', '초록 화분'], ['빨간색', '향초'], ['노란색', '도자기 컵'], ['흰색', '은반지'], ['남색', '텀블러']];
      final colors = <int, String>{}, items = <int, Set<String>>{};
      for (final (s, male) in people) {
        for (var d = 0; d < 60; d++) {
          final day = DateTime(2026, 1, 1).add(Duration(days: d));
          colors[s.luckyElem] = todayFortune(s, day, male).color;
          (items[s.luckyElem] ??= {}).add(dayFortune(s, male, day).lucky[1]);
        }
      }
      expect(colors, isNotEmpty);
      for (var e = 0; e < 5; e++) {
        for (final w in words[e]) {
          expect(elemNeed[e], contains(w));
        }
        if (colors[e] != null) {
          expect(colors[e], words[e][0]);
          expect(items[e], contains(words[e][1]));
        }
      }
    });

    test('행운 음식·물건은 행운 오행(용신), 조심할 것은 넘치는 오행에서 고른다', () {
      const weakWords = [['샐러드', '녹차', '시금치', '청포도', '초록', '나무', '식물'], ['토마토', '딸기', '떡볶이', '커피', '빨간', '향초', '선글라스'], ['고구마', '단호박', '꿀떡', '된장', '노란', '도자기', '다이어리'], ['배', '우유', '두부', '흰', '은반지', '금속'], ['미역국', '블루베리', '검은콩', '보리차', '텀블러', '남색', '유리']];
      for (final (s, male) in people) {
        final f = dayFortune(s, male, DateTime(2026, 12, 23));
        for (final l in f.lucky) {
          expect(weakWords[s.luckyElem].any(l.contains), isTrue, reason: '행운 ${elemKo[s.luckyElem]} → $l');
        }
      }
    });

    test('행운 색·방향·숫자는 행운 오행(용신)의 전통 대응(목=초록·동·3,8 …)', () {
      const color = ['초록색', '빨간색', '노란색', '흰색', '남색'], dir = ['동쪽', '남쪽', '가운데', '서쪽', '북쪽'];
      const nums = [[3, 8], [2, 7], [5, 10], [4, 9], [1, 6]];
      for (final (s, male) in people) {
        final f = todayFortune(s, DateTime(2026, 12, 23), male);
        expect(f.color, color[s.luckyElem]);
        expect(f.direction, dir[s.luckyElem]);
        expect(nums[s.luckyElem], contains(f.number));
      }
    });
  });

  group('궁합 규칙', () {
    // 원하는 일주·띠를 가진 날짜를 찾는다(천간·지지 음양이 같아야 일주가 있다)
    final cache = <String, Saju>{};
    Saju byDay(int gan, int zhi, int yearZhi) {
      assert(gan % 2 == zhi % 2);
      return cache.putIfAbsent('$gan$zhi$yearZhi', () {
        for (var d = DateTime(1984, 3, 1); d.year < 2030; d = d.add(const Duration(days: 1))) {
          final s = Saju.of(Profile('x', true, d, false));
          if (s.me == gan && s.day.zhi == zhi && s.pillars[0]!.zhi == yearZhi) return s;
        }
        throw StateError('없음');
      });
    }

    // 규칙표를 손으로 다시 적어 대조한다: 60 + 일간 + 자리 + 띠 + 도화(애인) + 부족 오행 보완
    int expected(Saju a, Saju b, Relation r, bool am, bool bm) {
      var v = 60;
      final d = (ganElem(b.me) - ganElem(a.me) + 5) % 5;
      final same = d == 0, help = d == 1 || d == 4;
      final hap = (a.me - b.me).abs() == 5;
      final dayZ = isHarmony(a.day.zhi, b.day.zhi) ? 1 : isClash(a.day.zhi, b.day.zhi) ? -1 : 0;
      final am1 = a.pillars[1]!.zhi, bm1 = b.pillars[1]!.zhi;
      final monZ = isHarmony(am1, bm1) ? 1 : isClash(am1, bm1) ? -1 : 0;
      final p = a.pillars[0]!.zhi, q = b.pillars[0]!.zhi;
      final yr = (p != q && p % 4 == q % 4) ? 1 : isClash(p, q) ? -1 : 0;
      switch (r) {
        case Relation.lover:
          // 남자의 재성 = 여자의 관성 → 남자 쪽이 극하면 배우자 별
          final star = am == bm ? 0 : (d == 2) == am ? 12 : -8;
          v += hap ? 18 : same ? 4 : help ? 10 : star;
          v += 14 * dayZ + 5 * yr;
          if (peachOf(a.day.zhi) == b.day.zhi || peachOf(b.day.zhi) == a.day.zhi) v += 4;
        case Relation.friend:
          v += hap ? 12 : same ? 14 : help ? 10 : -8;
          v += 6 * dayZ + 12 * yr;
        case Relation.coworker:
          v += hap ? 12 : same ? -4 : help ? 14 : 0;
          v += 12 * monZ + 5 * yr;
      }
      if (b.elemCount[a.weakElem] >= 2) v += 4;
      if (a.elemCount[b.weakElem] >= 2) v += 4;
      return v.clamp(30, 99);
    }

    Compat of(Saju a, Saju b, Relation r, {bool male = true, bool otherMale = false}) =>
        compat(a, b, r, male: male, otherMale: otherMale);

    // 여러 해·달·날에 태어난 40명
    final crowd = [
      for (var i = 0; i < 40; i++)
        Saju.of(Profile('x', true, DateTime(1970, 1, 1).add(Duration(days: i * 397)), false))
    ];

    test('관계 셋 × 성별 조합 모두 점수가 규칙표와 같고, 두 사람을 바꿔 봐도 같다', () {
      for (final r in Relation.values) {
        for (final am in [true, false]) {
          for (final bm in [true, false]) {
            for (final a in crowd) {
              for (final b in crowd) {
                final c = compat(a, b, r, male: am, otherMale: bm), s = c.score;
                expect(s, expected(a, b, r, am, bm), reason: '$r $am $bm');
                final back = compat(b, a, r, male: bm, otherMale: am);
                expect((back.score, back.title), (s, c.title));
                // 낮은 점수에 좋은 별명이 붙지 않는다
                expect(RegExp('티격태격|서로 배우는').hasMatch(c.title), s < 60);
              }
            }
          }
        }
      }
    });

    test('천간합 5쌍(甲己 乙庚 丙辛 丁壬 戊癸)은 애인에게 가장 좋은 풀이', () {
      for (var a = 0; a < 5; a++) {
        final me = byDay(a, a % 2 == 0 ? 2 : 3, 6), you = byDay(a + 5, (a + 5) % 2 == 0 ? 0 : 1, 6);
        expect(of(me, you, Relation.lover).lines.first, contains('짝으로'));
      }
    });

    test('애인: 남자는 재성, 여자는 관성만 연인 별. 동성은 별점을 매기지 않는다', () {
      final gab = byDay(0, 2, 6), mu = byDay(4, 0, 6); // 甲이 戊를 극함
      const star = '연인 별';
      expect(of(gab, mu, Relation.lover).lines.first, contains(star)); // 甲 남자 → 재성
      expect(of(mu, gab, Relation.lover, male: false, otherMale: true).lines.first, contains(star)); // 戊 여자 → 관성
      expect(of(gab, mu, Relation.lover, male: false, otherMale: true).lines.first, isNot(contains(star)));
      expect(of(gab, mu, Relation.lover, otherMale: true).lines.first, isNot(contains(star)));
    });

    test('친구는 비겁(친구 별), 동료는 인성·식상이 가장 높다', () {
      final me = byDay(0, 2, 6);
      expect(of(me, byDay(0, 0, 6), Relation.friend).lines.first, contains('친구 별'));
      expect(of(me, byDay(8, 0, 6), Relation.coworker).lines.first, contains('도와주는')); // 癸水·壬水 → 인성
      expect(of(me, byDay(6, 0, 6), Relation.coworker).lines.first, contains('긴장')); // 庚 → 관성
    });

    test('동료는 태어난 달, 애인·친구는 태어난 날을 본다', () {
      final me = byDay(0, 2, 6), clash = byDay(2, 8, 6);
      expect(of(me, clash, Relation.lover).lines.join(), contains('배우자 자리끼리 부딪혀요'));
      expect(of(me, clash, Relation.friend).lines.join(), contains('오래 붙어 있으면'));
      final work = of(me, clash, Relation.coworker);
      expect(work.parts.map((e) => e.$1).join(), contains('태어난 달'));
      expect(work.lines.join(), isNot(contains('배우자')));
    });

    test('관계마다 높음·보통·낮음이 모두 나오고 한쪽으로 쏠리지 않는다', () {
      for (final r in Relation.values) {
        final all = [for (final a in crowd) for (final b in crowd) of(a, b, r).score];
        final hi = all.where((s) => s >= 80).length / all.length, lo = all.where((s) => s < 60).length / all.length;
        // ignore: avoid_print
        print('$r 80↑ ${(hi * 100).round()}% · 60↓ ${(lo * 100).round()}% · 평균 ${(all.reduce((a, b) => a + b) / all.length).round()}');
        expect(hi, inInclusiveRange(0.05, 0.35), reason: '$r');
        expect(lo, inInclusiveRange(0.05, 0.45), reason: '$r');
      }
    });
  });

  group('분포 — 1년 동안 한쪽으로 쏠리지 않는지', () {
    test('총운 신남(78↑)·시무룩(62↓)이 각각 5~20%, 분야마다 높음·보통·낮음이 모두 나온다', () {
      var n = 0, hi = 0, lo = 0;
      final tiers = {for (final a in Area.values) a: <int>{}};
      for (final (s, male) in people) {
        for (var d = 0; d < 365; d++) {
          final f = dayFortune(s, male, DateTime(2026, 1, 1).add(Duration(days: d)));
          n++;
          if (f.total >= 78) hi++;
          if (f.total <= 62) lo++;
          for (final a in f.areas) {
            tiers[a.area]!.add(a.score >= 75 ? 0 : a.score >= 55 ? 1 : 2);
          }
        }
      }
      expect(hi / n, inInclusiveRange(0.05, 0.20));
      expect(lo / n, inInclusiveRange(0.05, 0.20));
      for (final a in Area.values) {
        expect(tiers[a], {0, 1, 2}, reason: a.ko);
      }
    });

    test('달력 점수 = 그날 운세 총운, 한 달에 좋은 날이 너무 많거나 없지 않다', () {
      for (final (s, male) in people) {
        final days = [for (var d = 1; d <= 31; d++) DateTime(2026, 12, d)];
        for (final d in days) {
          expect(dayScore(s, male, d), dayFortune(s, male, d).total);
        }
        final good = days.where((d) => dayScore(s, male, d) >= 78).length;
        expect(good, lessThanOrEqualTo(12));
      }
    });
  });

  group('평생 사주풀이', () {
    // 2000-01-01 12:00 = 己卯 丙子 戊午 戊午, 일간 戊(흙)
    final p2000f = Profile('a', false, DateTime(2000, 1, 1, 12, 30), true);
    final s2000 = Saju.of(p2000f);

    test('지장간 본기는 그 지지의 오행과 같다', () {
      for (var z = 0; z < 12; z++) {
        expect(ganElem(hiddenGan[z][0]), zhiElem(z), reason: zhiHanja[z]);
      }
    });

    test('세기 계산: 겉 천간 1 · 본기 1 · 나머지 지장간 0.3 · 태어난 달 2배 (손 계산과 같다)', () {
      // 비겁: 己·戊(천간) 2 + 午 속 己 0.3×2 = 2.6 / 재성: 子 속 癸 ×2 = 2 / 관성: 卯 1 / 인성: 丙 1 + 午 속 丁 2 = 3
      final w = groupPower(s2000);
      for (final (g, v) in [2.6, 0.0, 2.0, 1.0, 3.0].indexed) {
        expect(w[g], closeTo(v, 1e-9), reason: groupPlain[g]);
      }
      expect(isStrong(s2000), isTrue); // 돕는 쪽 5.6 ≥ 빼는 쪽 3
      expect(natureOf(s2000).title, '깊이 파고드는 공부형'); // 가장 센 것 = 인성, 신강
    });

    test('억부: 신강이면 식상·재성·관성, 신약이면 비겁·인성이 좋은 기운', () {
      expect([for (var g = 0; g < 5; g++) helps(true, g)], [false, true, true, true, false]);
      expect([for (var g = 0; g < 5; g++) helps(false, g)], [true, false, false, false, true]);
    });

    test('연애: 여자는 관성, 남자는 재성이 연인 별 / 배우자 자리는 일지 / 도화', () {
      final f = loveOf(s2000, false), m = loveOf(s2000, true);
      expect(f.partnerElem, 0); // 흙 일간 여자 → 나무(관성)
      expect(m.partnerElem, 4); // 흙 일간 남자 → 물(재성)
      expect(f.title, '기대고 싶은 포근형'); // 일지 午 본기 丁 = 인성
      expect(f.stars, contains('알맞게')); // 관성: 卯 하나
      expect(m.stars, contains('알맞게')); // 재성: 子 하나
      expect(f.charm, isNotNull); // 卯년생 도화 = 子, 달에 子가 있다
    });

    test('대운: 남자 양년·여자 음년은 순행, 반대는 역행. 월주에서 한 칸씩, 10년씩 이어진다', () {
      for (var y = 1960; y < 2010; y += 3) {
        for (final male in [true, false]) {
          final p = Profile('a', male, DateTime(y, (y % 12) + 1, 10, 9), true);
          final s = Saju.of(p);
          final l = lifeLuck(p);
          final forward = male == (s.pillars[0]!.gan % 2 == 0);
          final step = forward ? 1 : -1;
          expect(l.length, 8);
          var prev = s.pillars[1]!;
          for (final x in l) {
            expect(x.pillar.gan, (prev.gan + step + 10) % 10, reason: '$y $male');
            expect(x.pillar.zhi, (prev.zhi + step + 12) % 12, reason: '$y $male');
            expect(x.endYear - x.startYear, 9);
            prev = x.pillar;
          }
          for (var i = 1; i < l.length; i++) {
            expect(l[i].startYear, l[i - 1].endYear + 1);
            expect(l[i].title, isNot(l[i - 1].title), reason: '이어지는 10년은 이름이 달라야 한다');
          }
          expect(l.first.startAge, inInclusiveRange(0, 10));
          for (final x in l) {
            expect(x.good, helps(isStrong(s), tenGodGroup(s.me, x.pillar.gan)));
            expect(x.score, inInclusiveRange(40, 86));
          }
        }
      }
    });

    test('성향 10가지가 고르게 나오고, 화면 문구에 명리 용어가 없다', () {
      final seen = <String, int>{};
      for (final (s, male) in people) {
        seen.update(natureOf(s).title, (v) => v + 1, ifAbsent: () => 1);
        final l = loveOf(s, male);
        for (final t in [natureOf(s).title, natureOf(s).text, natureOf(s).why, l.title, l.text, l.stars, l.charm ?? '']) {
          for (final w in ['비겁', '식상', '재성', '관성', '인성', '십신', '대운', '신강', '신약', '일간', '일지', '도화', '지장간']) {
            expect(t.contains(w), isFalse, reason: '"$w" in $t');
          }
        }
      }
      // 1960~2009년 생 넓게: 10가지가 모두 3~25% 사이로 나온다
      final all = <String, int>{};
      var n = 0;
      for (var d = DateTime(1960, 1, 1); d.year < 2010; d = d.add(const Duration(days: 11))) {
        for (final h in [3, 15]) {
          final t = natureOf(Saju.of(Profile('a', true, DateTime(d.year, d.month, d.day, h), true))).title;
          all.update(t, (v) => v + 1, ifAbsent: () => 1);
          n++;
        }
      }
      expect(all.length, 10, reason: '$all');
      for (final e in all.entries) {
        expect(e.value / n, inInclusiveRange(0.03, 0.25), reason: e.key);
      }
      expect(seen, isNotEmpty);
    });

    test('행운 기운(용신): 신강이면 식상·재성·관성, 신약이면 비겁·인성 중 가장 약한 무리', () {
      // s2000: 신강, 식상 0 · 재성 2 · 관성 1 → 식상(흙이 만드는 금)
      expect(s2000.luckyElem, 3);
      for (final (s, _) in people) {
        final w = groupPower(s);
        final g = elemGroup(s.me, s.luckyElem);
        expect(helps(isStrong(s), g), isTrue);
        for (var o = 0; o < 5; o++) {
          if (helps(isStrong(s), o)) expect(w[g], lessThanOrEqualTo(w[o]));
        }
      }
    });

    test('신살 표: 역마 寅亥申巳 · 도화 酉午卯子 · 화개 辰丑戌未 · 천을귀인', () {
      // 申子辰 / 巳酉丑 / 寅午戌 / 亥卯未
      for (final (zs, travel, peach, art) in [([8, 0, 4], 2, 9, 4), ([5, 9, 1], 11, 6, 1), ([2, 6, 10], 8, 3, 10), ([11, 3, 7], 5, 0, 7)]) {
        for (final z in zs) {
          expect(travelOf(z), travel, reason: zhiHanja[z]);
          expect(peachOf(z), peach, reason: zhiHanja[z]);
          expect(artOf(z), art, reason: zhiHanja[z]);
        }
      }
      // 甲戊庚 丑未, 乙己 子申, 丙丁 亥酉, 辛 寅午, 壬癸 卯巳
      const noble = {0: {1, 7}, 4: {1, 7}, 6: {1, 7}, 1: {0, 8}, 5: {0, 8}, 2: {9, 11}, 3: {9, 11}, 7: {2, 6}, 8: {3, 5}, 9: {3, 5}};
      for (final e in noble.entries) {
        expect(nobleOf[e.key].toSet(), e.value, reason: ganHanja[e.key]);
      }
      // s2000 己卯 丙子 戊午 戊午: 卯년 도화 子(달) 있음, 午날 역마 申·화개 戌 없음, 戊 귀인 丑未 없음
      expect(starsOf(s2000), [1]);
    });

    test('삼재: 2022~24 원숭이·쥐·용, 2025~27 돼지·토끼·양 (들·눌·날 순서)', () {
      for (final z in [8, 0, 4]) {
        expect([for (var y = 2021; y <= 2025; y++) samjaeOf(z, yearPillar(y).zhi)], [null, 0, 1, 2, null]);
      }
      for (final z in [11, 3, 7]) {
        expect([for (var y = 2025; y <= 2028; y++) samjaeOf(z, yearPillar(y).zhi)], [0, 1, 2, null]);
      }
    });

    test('앞으로 5년: 해가 이어지고, 충이면 부딪히는 해 · 삼재면 삼재 문구', () {
      for (final (s, male) in people) {
        final ys = nextYears(s, male, 2026);
        expect([for (final y in ys) y.year], [2026, 2027, 2028, 2029, 2030]);
        for (final y in ys) {
          final f = yearFortune(s, male, y.year);
          expect(y.score, f.total);
          expect(y.samjae, samjaeOf(s.pillars[0]!.zhi, f.pillar.zhi));
          if (f.clash) expect(y.title, contains('부딪히는'));
          if (!f.clash && y.samjae != null) expect(y.title, contains('삼재'));
        }
      }
    });

    test('미래의 짝: 하는 일·분위기는 연인 별 오행, 인연 오는 해는 연인 별·도화·합인 해', () {
      final f = mateOf(s2000, false, 2026), m = mateOf(s2000, true, 2026);
      expect(f.jobs, contains('교육')); // 여자 → 나무
      expect(m.jobs, contains('연구')); // 남자 → 물
      expect(f.dating, '기대어 쉬는 연애'); // 일지 午 본기 丁 = 인성
      for (final (s, male) in people) {
        final mate = mateOf(s, male, 2026);
        expect(mate.years.length, lessThanOrEqualTo(3));
        for (final y in mate.years) {
          final p = yearPillar(y);
          expect(y, inInclusiveRange(2026, 2035));
          expect(
            tenGodGroup(s.me, p.gan) == (male ? 2 : 3) ||
                {peachOf(s.pillars[0]!.zhi), peachOf(s.day.zhi)}.contains(p.zhi) ||
                isHarmony(s.day.zhi, p.zhi),
            isTrue,
          );
        }
      }
    });

    test('평생 재물 흐름: 4시기 30~99, 재성 10년은 신강이면 +10 · 신약이면 −4', () {
      for (var y = 1960; y < 2010; y += 7) {
        for (final male in [true, false]) {
          final w = wealthFlow(Profile('a', male, DateTime(y, 3, 10, 9), true));
          expect(w.length, 4);
          for (final v in w) {
            expect(v, inInclusiveRange(30, 99));
          }
        }
      }
      // 초년(0~19세)이 한 10년 흐름 안에 다 들어가는 사람을 찾아 손 계산과 비교
      for (var y = 1960; y < 2010; y++) {
        final p = Profile('a', y.isEven, DateTime(y, 6, 15, 9), true);
        final l = lifeLuck(p);
        if (l.first.startAge != 0 || l.first.endAge < 9) continue;
        final strong = isStrong(Saju.of(p));
        int m(LifeLuck x) => x.score + (x.group == 2 ? (strong ? 10 : -4) : 0) + (x.group == 1 && strong ? 4 : 0);
        final want = ([for (var a = 0; a < 20; a++) m(l.firstWhere((x) => a <= x.endAge))].reduce((a, b) => a + b) / 20).round();
        expect(wealthFlow(p)[0], want.clamp(30, 99));
      }
    });

    test('새 문구에도 명리 용어가 없다', () {
      final texts = [
        ...starInfo.expand((e) => [e.$1, e.$2]),
        ...elemNeed,
        for (final (s, male) in people) ...[
          ...nextYears(s, male, 2026).map((y) => y.title),
          ...mateOf(s, male, 2026).jobs,
          ...mateOf(s, male, 2026).mood,
          mateOf(s, male, 2026).dating,
        ],
      ];
      for (final t in texts) {
        for (final w in ['비겁', '식상', '재성', '관성', '인성', '십신', '대운', '신강', '신약', '일간', '일지', '도화', '지장간', '역마', '화개', '귀인', '용신']) {
          expect(t.contains(w), isFalse, reason: '"$w" in $t');
        }
      }
    });
  });
}
