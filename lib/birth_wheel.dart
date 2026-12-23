import 'dart:math';

import 'package:flutter/cupertino.dart';

import 'saju.dart';

/// 생일 휠. 양력은 기본 날짜 휠, 음력은 같은 모양에 29·30일까지 나오는 휠.
/// (기본 휠은 양력 달력이라 음력 2월 30일 같은 날을 고를 수 없다)
class BirthWheel extends StatelessWidget {
  final bool lunar, leap;
  final Ymd value;
  final ValueChanged<Ymd> onChanged;
  const BirthWheel({
    super.key,
    required this.lunar,
    required this.leap,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => lunar
      ? LunarDatePicker(leap: leap, value: value, onChanged: onChanged)
      : CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: DateTime(value.$1, value.$2, value.$3),
          minimumYear: 1920,
          maximumDate: DateTime.now(),
          dateOrder: DatePickerDateOrder.ymd,
          onDateTimeChanged: (d) => onChanged((d.year, d.month, d.day)),
        );
}

/// 양력↔음력을 바꿀 때 고르던 숫자를 그대로 두되, 그 달력에 없는 날이면 가까운 날로
Ymd switchCalendar(Ymd v, {required bool toLunar}) {
  final (y, m, d) = v;
  if (toLunar) return (y, m, min(d, 30));
  final day = DateTime(y, m, min(d, DateTime(y, m + 1, 0).day)),
      now = DateTime.now();
  final ok = day.isAfter(now) ? now : day;
  return (ok.year, ok.month, ok.day);
}

class LunarDatePicker extends StatefulWidget {
  final bool leap;
  final Ymd value;
  final ValueChanged<Ymd> onChanged;
  const LunarDatePicker({
    super.key,
    required this.leap,
    required this.value,
    required this.onChanged,
  });
  @override
  State<LunarDatePicker> createState() => _LunarDatePickerState();
}

class _LunarDatePickerState extends State<LunarDatePicker> {
  static const _firstYear = 1920, _pad = 12.0;
  late int y = widget.value.$1, m = widget.value.$2, d = widget.value.$3;
  late final years = FixedExtentScrollController(initialItem: y - _firstYear);
  late final months = FixedExtentScrollController(initialItem: m - 1);
  late final days = FixedExtentScrollController(initialItem: d - 1);

  int get _dayCount => lunarMonthDays(y, m, widget.leap);

  @override
  void didUpdateWidget(LunarDatePicker old) {
    super.didUpdateWidget(old);
    if (old.leap != widget.leap) _settle();
  }

  @override
  void dispose() {
    years.dispose();
    months.dispose();
    days.dispose();
    super.dispose();
  }

  void _picked() => widget.onChanged((y, m, d));

  /// 다 돌린 뒤 그 달에 없는 날이면 마지막 날로 굴려 준다
  void _settle() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {});
      if (d > _dayCount) {
        days.animateToItem(
          days.selectedItem - (d - _dayCount),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  double _width(TextStyle style, Iterable<String> labels) => labels
      .map(
        (s) => TextPainter.computeWidth(
          text: TextSpan(text: s, style: style),
          textDirection: TextDirection.ltr,
        ),
      )
      .reduce(max);

  @override
  Widget build(BuildContext context) {
    final l = CupertinoLocalizations.of(context);
    final theme = CupertinoTheme.of(context).textTheme.dateTimePickerTextStyle;
    final style = theme.copyWith(
      color: CupertinoDynamicColor.maybeResolve(theme.color, context),
    );
    final off = theme.copyWith(
      color: CupertinoDynamicColor.resolve(
        CupertinoColors.inactiveGray,
        context,
      ),
    );
    final w = [
      _width(style, [l.datePickerYear(2018)]),
      _width(style, [for (var i = 1; i <= 12; i++) l.datePickerMonth(i)]),
      _width(style, [for (var i = 1; i <= 30; i++) l.datePickerDayOfMonth(i)]),
    ];

    Widget column(
      int i,
      FixedExtentScrollController c,
      List<Widget> items,
      ValueChanged<int> on,
    ) => NotificationListener<ScrollEndNotification>(
      onNotification: (_) {
        _settle();
        return false;
      },
      child: CupertinoPicker(
        scrollController: c,
        offAxisFraction: (i - 1) * 0.3,
        itemExtent: 32,
        useMagnifier: true,
        magnification: 2.35 / 2.1,
        squeeze: 1.25,
        looping: i > 0,
        selectionOverlay: CupertinoPickerDefaultSelectionOverlay(
          capStartEdge: i == 0,
          capEndEdge: i == 2,
        ),
        onSelectedItemChanged: on,
        children: [
          for (final item in items)
            Padding(
              padding: i == 0
                  ? EdgeInsets.zero
                  : const EdgeInsets.only(right: _pad),
              child: Align(
                alignment: i == 2
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: SizedBox(
                  width: w[i] + _pad,
                  child: Align(
                    alignment: i == 0
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: item,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final cols = [
      column(
        0,
        years,
        [
          for (var i = _firstYear; i <= DateTime.now().year; i++)
            Text(l.datePickerYear(i), style: style),
        ],
        (i) {
          y = _firstYear + i;
          _picked();
        },
      ),
      column(
        1,
        months,
        [
          for (var i = 1; i <= 12; i++)
            Text(l.datePickerMonth(i), style: style),
        ],
        (i) {
          m = i + 1;
          _picked();
        },
      ),
      column(
        2,
        days,
        [
          for (var i = 1; i <= 30; i++)
            Text(l.datePickerDayOfMonth(i), style: i > _dayCount ? off : style),
        ],
        (i) {
          d = i + 1;
          _picked();
        },
      ),
    ];
    return MediaQuery.withNoTextScaling(
      child: LayoutBuilder(
        builder: (context, box) {
          // 기본 휠처럼 320 까지만 벌리고 가운데 둔다
          final need = w.reduce((a, b) => a + b) + _pad * 6;
          final rest = min(box.maxWidth, max(need, 320.0)) - need;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                SizedBox(
                  width: max(0, w[i] + _pad * 2 + (i == 1 ? 0 : rest / 2)),
                  child: cols[i],
                ),
            ],
          );
        },
      ),
    );
  }
}
