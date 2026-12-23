import 'package:flutter_test/flutter_test.dart';
import 'package:unse_watdaeng/saju.dart';

void main() {
  test('2000-01-01 12:00 사주는 기묘년 병자월 무오일 무오시', () {
    final s = Saju.of(Profile('a', true, DateTime(2000, 1, 1, 12), true));
    expect(s.pillars.map((p) => p!.ko), ['기묘', '병자', '무오', '무오']);
    expect(s.elemCount.reduce((a, b) => a + b), 8);
  });

  test('시간 모르면 시주 없이 6글자', () {
    final s = Saju.of(Profile('a', true, DateTime(2000, 1, 1), false));
    expect(s.pillars[3], isNull);
    expect(s.elemCount.reduce((a, b) => a + b), 6);
  });

  test('십신·음력 변환', () {
    expect(tenGodName(0, 6), '편관'); // 갑 → 경
    expect(tenGodName(0, 7), '정관'); // 갑 → 신
    expect(lunarToSolar(2000, 1, 1, false), DateTime(2000, 2, 5));
    expect(lunarToSolar(2001, 3, 1, true), isNull); // 2001년 윤달은 4월
  });

  test('오늘의 운세는 같은 날 같은 결과, 점수 범위 안', () {
    final s = Saju.of(Profile('a', false, DateTime(1995, 5, 5, 8), true));
    final d = DateTime(2026, 12, 23);
    expect(todayFortune(s, d).score, todayFortune(s, d).score);
    for (var i = 0; i < 60; i++) {
      final f = todayFortune(s, d.add(Duration(days: i)));
      expect(f.score, inInclusiveRange(30, 99));
    }
  });

  group('분야별·기간별 운세', () {
    final s = Saju.of(Profile('a', false, DateTime(1995, 5, 5, 8), true));

    test('월운·세운 기둥', () {
      expect(monthPillar(DateTime(2026, 12, 23)).hanja, '庚子');
      expect(yearPillar(2027).hanja, '丁未');
    });

    test('같은 입력 같은 결과, 점수 30~99, dayScore = total', () {
      final d = DateTime(2026, 12, 23);
      final a = dayFortune(s, false, d), b = dayFortune(s, false, d);
      expect([for (final x in a.areas) x.score], [for (final x in b.areas) x.score]);
      expect(a.lucky, b.lucky);
      expect(a.caution, b.caution);
      expect(todayFortune(s, d, false).score, a.total);
      for (final male in [true, false]) {
        for (var i = 0; i < 120; i++) {
          final day = d.add(Duration(days: i * 3));
          final fs = [dayFortune(s, male, day), monthFortune(s, male, day), yearFortune(s, male, 2000 + i)];
          for (final f in fs) {
            expect(f.total, inInclusiveRange(30, 99));
            expect(f.areas.length, 5);
            for (final x in f.areas) {
              expect(x.score, inInclusiveRange(30, 99));
            }
            expect(f.lucky.length, 2);
          }
          expect(dayScore(s, male, day), fs[0].total);
        }
      }
    });

    // 일간 甲, 일지 午, 년지 午 → 도화는 卯
    final gab = Saju([Pillar.parse('甲午'), Pillar.parse('甲子'), Pillar.parse('甲午'), null]);

    test('여자: 관성 날 애정 > 식상 날 애정', () {
      expect(loveBaseFemale[3], greaterThan(loveBaseFemale[1]));
      // 같은 지지(申), 천간만 庚(관성) vs 丙(식상)
      final kwan = fortuneFor(gab, false, Pillar.parse('庚申'), '', 1)[Area.love].score;
      final sik = fortuneFor(gab, false, Pillar.parse('丙申'), '', 1)[Area.love].score;
      expect(kwan, greaterThan(sik));
    });

    test('도화 지지면 애정 +12', () {
      final peach = fortuneFor(gab, false, Pillar.parse('乙卯'), '', 1)[Area.love].score;
      final plain = fortuneFor(gab, false, Pillar.parse('乙巳'), '', 1)[Area.love].score;
      expect(peach - plain, 12);
    });

    test('천간합 궁합 > 상극 궁합', () {
      // 甲 vs 己(합) / 甲 vs 庚(상극), 일지·년지는 같게
      final hap = Saju([Pillar.parse('甲午'), Pillar.parse('甲子'), Pillar.parse('己午'), null]);
      final geuk = Saju([Pillar.parse('甲午'), Pillar.parse('甲子'), Pillar.parse('庚午'), null]);
      final c1 = compat(gab, hap, Relation.friend, male: true, otherMale: true),
          c2 = compat(gab, geuk, Relation.friend, male: true, otherMale: true);
      expect(c1.score, greaterThan(c2.score));
      expect(c1.score, inInclusiveRange(30, 99));
      expect(c1.lines.length, inInclusiveRange(3, 4));
    });
  });
}
