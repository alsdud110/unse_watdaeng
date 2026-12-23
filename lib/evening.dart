import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'main.dart' show Dog, dayTier, josa;
import 'saju.dart';

/// 저녁 알림 한 개: [day] 저녁에 떠서 다음 날([target]) 운세를 알려 준다.
class EveningNote {
  final DateTime day;
  final String title, body;
  const EveningNote(this.day, this.title, this.body);
  DateTime get target => DateTime(day.year, day.month, day.day + 1);
}

/// 저녁 [hour]시 알림 [count]일치. 날마다 운세가 달라 하루씩 따로 만든다.
/// 이미 [hour]시가 지났으면 내일 저녁부터.
List<EveningNote> eveningNotes(
  Dog dog,
  Profile profile,
  DateTime now,
  int hour, {
  int count = 30, // iOS 는 예약을 64개까지만 받는다
}) {
  final saju = Saju.of(profile);
  final first = now.hour >= hour ? 1 : 0;
  return [
    for (var i = first; i < first + count; i++)
      () {
        final day = DateTime(now.year, now.month, now.day + i);
        final pf = dayFortune(
          saju,
          profile.male,
          DateTime(day.year, day.month, day.day + 1),
        );
        final best = pf.areas.reduce((a, b) => a.score >= b.score ? a : b);
        return EveningNote(
          day,
          '${josa(dog.name, '이', '가')} 내일 운세를 물어왔어요',
          dog.say(
            '내일은 ${pf.total}점, ${dayTier(pf.total)}이에요. ${best.area.ko}운이 제일 좋아요!',
          ),
        );
      }(),
  ];
}

/// 알림 예약. 서버 없이 이 휴대폰이 직접 띄운다. 테스트는 가짜로 바꿔 끼운다.
abstract class EveningNotifier {
  /// 알림을 눌렀을 때 그 운세 날짜로 불린다.
  ValueChanged<DateTime>? onOpen;

  /// 알림을 눌러 앱이 켜졌으면 그 운세 날짜.
  Future<DateTime?> launchedFrom();
  Future<bool> requestPermission();

  /// 이전 예약을 지우고 새로 예약한다. 빈 목록이면 모두 끈다.
  Future<void> schedule(List<EveningNote> notes, int hour);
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
  Future<void> schedule(List<EveningNote> notes, int hour) =>
      _last = _last.then((_) => _schedule(notes, hour)).catchError((Object e) {
        debugPrint('저녁 알림 예약 실패: $e');
      });

  Future<void> _schedule(List<EveningNote> notes, int hour) async {
    await _ready;
    await _plugin.cancelAll();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'evening',
        '내일 운세 알림',
        channelDescription: '매일 저녁, 강아지가 내일 운세를 알려 줘요',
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
        hour,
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
