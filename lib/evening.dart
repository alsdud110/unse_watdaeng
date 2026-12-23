import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'main.dart' show Dog, badScore, goodScore, josa;
import 'saju.dart';

/// 알림 시각: 밤 11시 고정(대표 결정)
const noteHour = 23;

/// 밤 알림 한 개: [day] 밤에 떠서 다음 날([target]) 운세를 알려 준다.
class EveningNote {
  final DateTime day;
  final String title, body;
  const EveningNote(this.day, this.title, this.body);
  DateTime get target => DateTime(day.year, day.month, day.day + 1);
}

/// 제목: 강아지마다 자기 말투로. 키는 [Dog.image].
const noteTitles = {
  'kongi': [
    '내일 운세, 팩트로 정리했어',
    '자기 전에 이것만 보고 자',
    '내일 운세 나왔어. 볼 거지?',
    '흠, 내일 얘기 좀 하자',
    '돌려 말 안 해. 내일 운세야',
    '아직 안 자지? 내일 운세 왔어',
    '간식은 됐고, 내일 운세부터',
  ],
  'mongsil': [
    '와앙! 내일 운세 나왔어!',
    '잠깐! 내일 운세 보고 자!',
    '내일의 너, 완전 기대돼!',
    '두근두근, 내일 운세 왔어!',
    '꼬리 흔들면서 기다렸어!',
    '내일 운세 물어왔어, 칭찬해 줘!',
    '오늘도 최고였어! 내일은 말이야…',
  ],
  'baekgu': [
    '허허, 내일 운을 짚어 보았느니라',
    '잠들기 전에 한마디 듣고 가거라',
    '내일 일진을 펼쳐 두었느니라',
    '밤이 깊었구나. 내일 운세니라',
    '서두르지 말고 내일을 보거라',
    '이 할배가 내일을 미리 보았느니라',
    '오늘도 애썼구나. 내일은 말이다…',
  ],
  'choco': [
    '별들이 내일 얘기를 속삭여요~',
    '수정구슬에 내일이 비쳐요~',
    '굿나잇 전에 내일 운세 어때요~?',
    '오늘도 수고했어요, 내일 운세예요~',
    '우아하게 내일을 준비해요~',
    '쉿, 내일 운세가 도착했어요~',
    '별과 간지로 내일을 읽어 왔어요~',
  ],
  'gamja': [
    '헥헥! 내일 운세 물어왔어!',
    '짧은 다리로 달려왔어, 내일 운세!',
    '자기 전에 이거 받아!',
    '내일 운세 배달 완료!',
    '나 방금 내일 보고 왔어!',
    '간식 말고 내일 운세 가져왔어!',
    '엉덩이 씰룩, 내일 운세 왔어!',
  ],
};

/// 본문: 점수대별. {내일} = "내일(24일)" — 알림이 자정을 넘겨 떠도 어느 날인지 알 수 있게 꼭 넣는다.
/// {점수} {최고} {최저}(분야) {음식} {물건} {주의} 는 그날 운세로 채운다.
const noteBodies = (
  good: [
    '{내일}은 {점수}점, 운 좋은 날이에요. {최고}운이 활짝 열려요!',
    '{내일}은 미뤄 둔 일을 꺼내 보세요. {점수}점짜리 좋은 날이에요!',
    '빨간 도장 찍힌 날! {내일}은 {최고}운이 제일 반짝여요.',
    '{내일}은 자신 있게 나서도 좋아요. 총운이 {점수}점이에요!',
    '좋은 소식! {내일}은 {점수}점이에요. {물건}까지 챙기면 완벽해요.',
  ],
  mid: [
    '{내일}은 {점수}점, 무난하고 좋은 날이에요. {최고}운이 제일 좋아요!',
    '{내일}은 {최고}운에 기대 보세요. {최저}운은 살살 다뤄요.',
    '{내일}의 행운 음식은 {음식}! 총운은 {점수}점이에요.',
    '{내일}은 {물건} 하나 챙겨 나가요. 행운이 따라와요.',
    '{내일}은 평소처럼만 해도 충분해요. {최고}운이 살짝 웃고 있어요.',
    '{내일} 조심할 것은 딱 하나, {주의}! 나머지는 순조로워요.',
    '{내일} 운세 점수는 {점수}점! 어떤 운이 제일 높을까요?',
    '{내일}은 {최고}운이 앞장서요. 가벼운 마음으로 푹 자요.',
    '{내일} 점심은 {음식} 어때요? 부족한 기운을 채워 줘요.',
  ],
  low: [
    '{내일}은 {점수}점, 살살 쉬어 가는 날이에요. 오늘은 일찍 자요.',
    '{내일}은 천천히 가도 괜찮아요. 그래도 {최고}운은 든든해요.',
    '{내일}은 큰 결정은 잠깐 미뤄요. {음식} 먹고 힘내요!',
    '{내일}은 {최저}운만 조심하면 돼요. 제가 옆에 있을게요.',
    '{내일}은 {물건}이 부적이에요. 무리하지 말고 쉬엄쉬엄 가요.',
  ],
);

/// 밤 알림 [count]일치. 날마다 운세가 달라 하루씩 따로 만들고, 문구는 날짜 순서로 돌려 써서
/// 이틀 연속 같은 문구가 나오지 않는다. 이미 밤 11시가 지났으면 내일 밤부터.
List<EveningNote> eveningNotes(
  Dog dog,
  Profile profile,
  DateTime now, {
  int count = 30, // iOS 는 예약을 64개까지만 받는다
}) {
  final saju = Saju.of(profile);
  final first = now.hour >= noteHour ? 1 : 0;
  EveningNote note(int i) {
    final day = DateTime(now.year, now.month, now.day + i);
    final target = DateTime(day.year, day.month, day.day + 1);
    final n = DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(2026)).inDays;
    final pf = dayFortune(saju, profile.male, target);
    final best = pf.areas.reduce((a, b) => a.score >= b.score ? a : b);
    final worst = pf.areas.reduce((a, b) => a.score <= b.score ? a : b);
    final bodies = pf.total >= goodScore
        ? noteBodies.good
        : pf.total > badScore
        ? noteBodies.mid
        : noteBodies.low;
    final titles = noteTitles[dog.image]!;
    final body = bodies[n % bodies.length]
        .replaceAll('{내일}', '내일(${target.day}일)')
        .replaceAll('{점수}', '${pf.total}')
        .replaceAll('{최고}', best.area.ko)
        .replaceAll('{최저}', worst.area.ko)
        .replaceAll('{음식}', pf.lucky[0])
        .replaceAll('{물건}이', josa(pf.lucky[1], '이', '가'))
        .replaceAll('{물건}', pf.lucky[1])
        .replaceAll('{주의}', pf.caution);
    return EveningNote(day, titles[n % titles.length], dog.say(body));
  }

  return [for (var i = first; i < first + count; i++) note(i)];
}

/// 알림 예약. 서버 없이 이 휴대폰이 직접 띄운다. 테스트는 가짜로 바꿔 끼운다.
abstract class EveningNotifier {
  /// 알림을 눌렀을 때 그 운세 날짜로 불린다.
  ValueChanged<DateTime>? onOpen;

  /// 알림을 눌러 앱이 켜졌으면 그 운세 날짜.
  Future<DateTime?> launchedFrom();
  Future<bool> requestPermission();

  /// 이전 예약을 지우고 새로 예약한다. 빈 목록이면 모두 끈다.
  Future<void> schedule(List<EveningNote> notes);
}

EveningNotifier eveningNotifier = LocalEveningNotifier();

class LocalEveningNotifier extends EveningNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  late final Future<void> _ready = _init();
  Future<void> _last = Future.value(); // 켜기·끄기가 겹쳐도 순서대로

  Future<void> _init() async {
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('시간대를 못 읽어 한국 시간으로: $e');
      tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_paw'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        final d = DateTime.tryParse(r.payload ?? '');
        if (d != null) onOpen?.call(d);
      },
    );
  }

  @override
  Future<DateTime?> launchedFrom() async {
    await _ready;
    final d = await _plugin.getNotificationAppLaunchDetails();
    return d?.didNotificationLaunchApp ?? false
        ? DateTime.tryParse(d!.notificationResponse?.payload ?? '')
        : null;
  }

  @override
  Future<bool> requestPermission() async {
    await _ready;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> schedule(List<EveningNote> notes) =>
      _last = _last.then((_) => _schedule(notes)).catchError((Object e) {
        debugPrint('밤 알림 예약 실패: $e');
      });

  Future<void> _schedule(List<EveningNote> notes) async {
    await _ready;
    await _plugin.cancelAll();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'evening',
        '내일 운세 알림',
        channelDescription: '매일 밤, 강아지가 내일 운세를 알려 줘요',
        styleInformation: BigTextStyleInformation(''), // 긴 문구도 다 보이게
      ),
      iOS: DarwinNotificationDetails(),
    );
    for (final (i, n) in notes.indexed) {
      final at = tz.TZDateTime(
        tz.local,
        n.day.year,
        n.day.month,
        n.day.day,
        noteHour,
      );
      if (!at.isAfter(tz.TZDateTime.now(tz.local))) continue;
      await _plugin.zonedSchedule(
        id: i,
        title: n.title,
        body: n.body,
        scheduledDate: at,
        notificationDetails: details,
        payload: n.target.toIso8601String(),
        // 정확한 시각 권한 없이 예약한다(그 권한은 알람 앱용). 최대 1시간쯤 늦게 올 수 있다.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
