import 'package:flutter/widgets.dart';

/// Big display text whose letters rise into place one after another. When
/// [text] changes the old letters leave the other way while the new ones
/// come in, so a change of name reads as one movement. [direction] 1 sends
/// letters up and out (moving forward), -1 down (moving back).
///
/// Always [lines] lines tall, so the layout around it never jumps. With
/// reduce motion the text just changes.
class LetterTitle extends StatefulWidget {
  const LetterTitle({
    super.key,
    required this.text,
    required this.style,
    this.direction = 1,
    this.lines = 2,
    this.textAlign = TextAlign.center,
  });

  final String text;
  final TextStyle style;
  final int direction;
  final int lines;
  final TextAlign textAlign;

  @override
  State<LetterTitle> createState() => _LetterTitleState();
}

class _LetterTitleState extends State<LetterTitle>
    with SingleTickerProviderStateMixin {
  static const _inCurve = Cubic(0.22, 1, 0.36, 1);
  static const _outCurve = Cubic(0.45, 0, 0.75, 0.3);

  late final _ctrl = AnimationController(vsync: this);
  String? _old;
  int _dir = 1;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _dir = widget.direction;
    _play();
  }

  @override
  void didUpdateWidget(LetterTitle old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text) return;
    _old = old.text;
    _dir = widget.direction;
    _play();
  }

  void _play() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _old = null;
      _ctrl.value = 1;
      return;
    }
    _ctrl.duration = Duration(milliseconds: _totalMs.round());
    _ctrl.forward(from: 0);
  }

  int _count(String? s) => s?.replaceAll(' ', '').length ?? 0;

  // Letter i of the new text starts at 120 + 22i ms and takes 620; letter i
  // of the old one starts at 11i and takes 300.
  double get _totalMs => [
    120 + 22 * (_count(widget.text) - 1) + 620.0,
    11 * (_count(_old) - 1) + 300.0,
  ].reduce((a, b) => a > b ? a : b);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final size = style.fontSize ?? 40;
    final lineHeight = size * (style.height ?? 1);
    return Semantics(
      label: widget.text,
      liveRegion: true,
      header: true,
      excludeSemantics: true,
      child: SizedBox(
        height: lineHeight * widget.lines,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final ms = _ctrl.value * (_ctrl.duration?.inMilliseconds ?? 0);
            final done = _ctrl.isCompleted || _ctrl.duration == null;
            return Stack(
              alignment: Alignment.bottomCenter,
              children: [
                if (_old != null && !done)
                  _layer(_old!, size, (i) {
                    final e = _outCurve.transform(
                      ((ms - 11 * i) / 300).clamp(0.0, 1.0),
                    );
                    return (-e * 1.1 * _dir, 1 - e);
                  }),
                _layer(widget.text, size, (i) {
                  if (done) return (0.0, 1.0);
                  final e = _inCurve.transform(
                    ((ms - 120 - 22 * i) / 620).clamp(0.0, 1.0),
                  );
                  return ((1 - e) * 1.1 * _dir, e);
                }),
              ],
            );
          },
        ),
      ),
    );
  }

  /// [text] as words of separate letters; [at] gives letter i's offset (in
  /// letter heights) and opacity.
  Widget _layer(String text, double size, (double, double) Function(int) at) {
    var i = 0;
    final space = size * 0.24;
    return Wrap(
      alignment: switch (widget.textAlign) {
        TextAlign.left || TextAlign.start => WrapAlignment.start,
        TextAlign.right || TextAlign.end => WrapAlignment.end,
        _ => WrapAlignment.center,
      },
      spacing: space,
      children: [
        for (final word in text.split(' '))
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final ch in word.characters)
                Builder(
                  builder: (context) {
                    final (dy, opacity) = at(i++);
                    return Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: FractionalTranslation(
                        translation: Offset(0, dy),
                        child: Text(
                          ch,
                          style: widget.style,
                          textScaler: TextScaler.noScaling,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
      ],
    );
  }
}
