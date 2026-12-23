import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'line_break.dart';

// 모션 규칙 한 곳에 모음. '동작 줄이기' 설정이면 글자 애니메이션과 스프링은 멈춘다.
// 온보딩(강아지 고르기 · 정보 입력)에는 쓰지 않는다(대표 결정).

OverlayEntry? _snack;

/// 내가 한 행동의 결과를 짧게 알린다: 아래에서 올라왔다(easeOut) 내려간다(easeIn).
void showAppSnack(BuildContext context, String message) {
  _snack?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Snack(message, () {
      entry.remove();
      if (_snack == entry) _snack = null;
    }),
  );
  _snack = entry;
  Overlay.of(context, rootOverlay: true).insert(entry);
}

class _Snack extends StatefulWidget {
  final String message;
  final VoidCallback onDone;
  const _Snack(this.message, this.onDone);
  @override
  State<_Snack> createState() => _SnackState();
}

class _SnackState extends State<_Snack> with SingleTickerProviderStateMixin {
  late final c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 160),
  )..forward();
  // 기본 1.3초, 긴 안내는 다 읽을 수 있게 글자 수만큼 더
  late final timer = Timer(
    Duration(
      milliseconds: 220 + (widget.message.length * 80).clamp(1300, 4000),
    ),
    () => c.reverse().whenComplete(() {
      if (mounted) widget.onDone();
    }),
  );

  @override
  void initState() {
    super.initState();
    timer;
  }

  @override
  void dispose() {
    timer.cancel();
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Positioned(
      left: 24,
      right: 24,
      // 아래 탭과 배너 광고(58) 바로 위
      bottom:
          MediaQuery.viewPaddingOf(context).bottom +
          MediaQuery.viewInsetsOf(context).bottom +
          138,
      child: IgnorePointer(
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 2), end: Offset.zero).animate(
            CurvedAnimation(
              parent: c,
              curve: Curves.easeOut,
              reverseCurve: Curves.easeIn,
            ),
          ),
          child: FadeTransition(
            opacity: c,
            child: Semantics(
              liveRegion: true,
              child: Material(
                color: colors.primary,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: FlowText(
                    widget.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: colors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 켜질 때 스프링으로 톡 튄다(아래 탭 아이콘).
class SpringPop extends StatefulWidget {
  final bool active;
  final Widget child;
  const SpringPop({super.key, required this.active, required this.child});
  @override
  State<SpringPop> createState() => _SpringPopState();
}

class _SpringPopState extends State<SpringPop>
    with SingleTickerProviderStateMixin {
  late final c = AnimationController.unbounded(vsync: this);

  @override
  void didUpdateWidget(SpringPop old) {
    super.didUpdateWidget(old);
    if (widget.active &&
        !old.active &&
        !MediaQuery.disableAnimationsOf(context)) {
      c.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 520, damping: 14),
          0,
          0,
          12,
        ),
      );
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (_, child) =>
        Transform.scale(scale: 1 + c.value * 0.5, child: child),
    child: widget.child,
  );
}

/// 일정한 속도로 도는 로딩.
class LinearSpinner extends StatefulWidget {
  final double size;
  const LinearSpinner({super.key, this.size = 20});
  @override
  State<LinearSpinner> createState() => _LinearSpinnerState();
}

class _LinearSpinnerState extends State<LinearSpinner>
    with SingleTickerProviderStateMixin {
  late final c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: c,
    child: CustomPaint(
      size: Size.square(widget.size),
      painter: _ArcPainter(IconTheme.of(context).color!),
    ),
  );
}

class _ArcPainter extends CustomPainter {
  final Color color;
  const _ArcPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) => canvas.drawArc(
    (Offset.zero & size).deflate(2),
    -1.57,
    4.2,
    false,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round,
  );
  @override
  bool shouldRepaint(_ArcPainter old) => old.color != color;
}

/// 화면에 처음 나올 때 한 번 0→1 로 진행한다. 글이 바뀌면 다시 재생하려면 key 를 준다.
class _Play extends StatelessWidget {
  final int ms;
  final Widget Function(double t) builder;
  const _Play(this.ms, this.builder);
  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? builder(1)
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: ms),
          builder: (_, t, _) => builder(t),
        );
}

/// 전체 [total]ms 가운데 [start]ms 부터 [each]ms 동안의 진행
double _part(double t, int total, int start, int each, Curve curve) =>
    curve.transform(((t * total - start) / each).clamp(0.0, 1.0));

/// 한 줄씩 순서대로 떠오른다(화면 제목).
class LineStagger extends StatelessWidget {
  final List<Widget> children;
  const LineStagger(this.children, {super.key});
  @override
  Widget build(BuildContext context) {
    final total = 420 + 90 * (children.length - 1);
    return _Play(
      total,
      (t) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, child) in children.indexed)
            _rise(_part(t, total, 90 * i, 420, Curves.easeOutCubic), 12, child),
        ],
      ),
    );
  }
}

Widget _rise(double v, double from, Widget child) => Opacity(
  opacity: v.clamp(0.0, 1.0),
  child: Transform.translate(offset: Offset(0, (1 - v) * from), child: child),
);

/// 단어가 차례로 떠오른다(운세 한 줄 제목). 줄바꿈은 띄어쓰기에서만.
class WordRise extends StatelessWidget {
  final String text;
  final TextStyle style;
  const WordRise(this.text, {super.key, required this.style});
  @override
  Widget build(BuildContext context) {
    final words = text.split(' ');
    final total = 380 + 90 * (words.length - 1);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: _Play(
        total,
        (t) => Wrap(
          children: [
            for (final (i, w) in words.indexed)
              _rise(
                _part(t, total, 90 * i, 380, Curves.easeOutBack),
                14,
                Text(i == words.length - 1 ? w : '$w ', style: style),
              ),
          ],
        ),
      ),
    );
  }
}

/// 흐림에서 선명하게(궁합 결과 이름표).
class BlurInText extends StatelessWidget {
  final String text;
  final TextStyle style;
  const BlurInText(this.text, {super.key, required this.style});
  @override
  Widget build(BuildContext context) => _Play(560, (t) {
    final v = Curves.easeOut.transform(t);
    final blur = (1 - v) * 8;
    return Opacity(
      opacity: v,
      child: ImageFiltered(
        enabled: blur > 0.05,
        imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: FlowText(text, style: style),
      ),
    );
  });
}

/// 값이 바뀌면 위로 굴러 바뀐다(달력의 달).
class RollText extends StatelessWidget {
  final String text;
  final TextStyle style;
  const RollText(this.text, {super.key, required this.style});
  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, a) => SlideTransition(
        position: Tween(
          begin: Offset(0, child.key == ValueKey(text) ? 1 : -1),
          end: Offset.zero,
        ).animate(a),
        child: FadeTransition(opacity: a, child: child),
      ),
      child: FittedBox(
        key: ValueKey(text),
        fit: BoxFit.scaleDown,
        child: Text(text, style: style),
      ),
    ),
  );
}
