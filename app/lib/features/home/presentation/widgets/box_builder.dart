import 'dart:async';

import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ui/scroll_reveal.dart';
import '../../application/cart_controller.dart';
import '../../domain/grocery.dart';
import 'produce_art.dart';

const _cream = Color(0xFFF6F1E4);

/// Build your own box of [Catalog.boxSize]: tap the fruit below to drop it
/// into a slot on the glowing stage, tap a slot's × to take it out. The
/// first time it scrolls into view it fills itself with a suggestion, one
/// piece at a time, unless you've started already.
class BoxBuilder extends StatefulWidget {
  const BoxBuilder({super.key, required this.onAddBox});

  /// [from] are the global rects of the slot pictures, in order.
  final void Function(List<GroceryItem> picks, List<Rect> from) onAddBox;

  @override
  State<BoxBuilder> createState() => _BoxBuilderState();
}

class _BoxBuilderState extends State<BoxBuilder>
    with SingleTickerProviderStateMixin {
  static const _choices = Catalog.boxChoices;

  /// Slot centres on the stage, as fractions.
  static const _slotAt = [
    Offset(0.5, 0.36),
    Offset(0.29, 0.64),
    Offset(0.71, 0.64),
  ];

  final _slots = List<GroceryItem?>.filled(Catalog.boxSize, null);
  final _keys = List.generate(Catalog.boxSize, (_) => GlobalKey());
  final _timers = <Timer>[];
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: 1,
  );
  Color _glow = _choices.first.tint;
  bool _touched = false;
  bool _added = false;

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _pulse.dispose();
    super.dispose();
  }

  List<GroceryItem> get _picks => [for (final s in _slots) ?s];

  int get _left => _slots.where((s) => s == null).length;

  void _suggest() {
    if (_touched) return;
    final still = MediaQuery.disableAnimationsOf(context);
    for (var i = 0; i < Catalog.boxSize; i++) {
      final pick = _choices[(i * 2) % _choices.length];
      if (still) {
        _fill(pick);
      } else {
        _timers.add(
          Timer(Duration(milliseconds: 250 + 160 * i), () {
            if (!_touched && mounted) _fill(pick);
          }),
        );
      }
    }
  }

  void _fill(GroceryItem item) {
    final i = _slots.indexOf(null);
    if (i < 0) return;
    setState(() {
      _slots[i] = item;
      _glow = item.tint;
      _added = false;
    });
    _flash();
  }

  void _empty(int i) {
    _touched = true;
    setState(() => _slots[i] = null);
    _flash();
  }

  void _flash() {
    if (!MediaQuery.disableAnimationsOf(context)) _pulse.forward(from: 0);
  }

  void _addBox() {
    if (_left > 0) return;
    _touched = true;
    final rects = [
      for (final k in _keys)
        if (k.currentContext?.findRenderObject() case final RenderBox b)
          b.localToGlobal(Offset.zero) & b.size,
    ];
    widget.onAddBox(_picks, rects);
    // Cleared just after the copies have taken off.
    _timers.add(
      Timer(const Duration(milliseconds: 60), () {
        if (!mounted) return;
        setState(() {
          _slots.fillRange(0, _slots.length, null);
          _added = true;
        });
      }),
    );
    _timers.add(
      Timer(const Duration(milliseconds: 1700), () {
        if (mounted) setState(() => _added = false);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final heading = AppText.largeTitle.copyWith(
      fontSize: 38,
      height: 0.95,
      letterSpacing: -1,
      color: _cream,
    );
    return ScrollReveal(
      onShown: _suggest,
      builder: (context, reveal) => Container(
        color: BrandColors.deepest,
        padding: const EdgeInsets.fromLTRB(
          AppSpace.page,
          AppSpace.x10,
          AppSpace.page,
          AppSpace.x10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              label:
                  'Build your ${Catalog.boxSize} box and save '
                  '${rupees(Catalog.boxSaving)}',
              excludeSemantics: true,
              child: LineRise(
                animation: reveal,
                style: heading,
                lines: [
                  'BUILD YOUR',
                  '${Catalog.boxSize} BOX &',
                  'SAVE ${rupees(Catalog.boxSaving)}',
                ],
              ),
            ),
            const SizedBox(height: AppSpace.x2),
            Text(
              'Pick any three. We pack them together, ripe on the same day.',
              style: AppText.callout.copyWith(color: _cream.withAlpha(190)),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: AspectRatio(
                  aspectRatio: 1.05,
                  child: LayoutBuilder(
                    builder: (context, box) => Stack(
                      children: [
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: _pulse,
                            builder: (context, _) =>
                                TweenAnimationBuilder<Color?>(
                                  tween: ColorTween(end: _glow),
                                  duration: const Duration(milliseconds: 500),
                                  builder: (context, glow, _) => DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: RadialGradient(
                                        colors: [
                                          glow!.withValues(
                                            alpha:
                                                0.5 +
                                                0.35 *
                                                    Curves.easeOut.transform(
                                                      _pulse.value,
                                                    ),
                                          ),
                                          glow.withValues(alpha: 0.18),
                                          glow.withValues(alpha: 0),
                                        ],
                                        stops: const [0, 0.38, 0.7],
                                      ),
                                    ),
                                  ),
                                ),
                          ),
                        ),
                        for (var i = 0; i < Catalog.boxSize; i++)
                          _slot(i, box.biggest),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < _choices.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _thumb(_choices[i])),
                ],
              ],
            ),
            const SizedBox(height: AppSpace.x6),
            _buyButton(),
          ],
        ),
      ),
    );
  }

  Widget _slot(int i, Size stage) {
    final item = _slots[i];
    final size = stage.width * 0.3;
    final at = Offset(
      _slotAt[i].dx * stage.width,
      _slotAt[i].dy * stage.height,
    );
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 250),
              opacity: item == null ? 1 : 0,
              child: Container(
                margin: EdgeInsets.all(size * 0.2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _cream.withAlpha(70), width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${i + 1}',
                  style: AppText.label.copyWith(color: _cream.withAlpha(120)),
                ),
              ),
            ),
          ),
          if (item != null)
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                key: ValueKey('${item.id}$i'),
                tween: Tween(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 550),
                curve: const Cubic(0.22, 0.8, 0.24, 1),
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, -size * 0.25 * (1 - t)),
                    child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
                  ),
                ),
                child: KeyedSubtree(
                  key: _keys[i],
                  child: ProduceArt(item.produce),
                ),
              ),
            ),
          if (item != null)
            Positioned(
              top: -6,
              left: size / 2 - 17,
              child: Semantics(
                container: true,
                button: true,
                label: 'Remove ${item.name}',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => _empty(i),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: BrandColors.deepest,
                      shape: BoxShape.circle,
                      border: Border.all(color: _cream, width: 1.6),
                    ),
                    child: const Icon(
                      CupertinoIcons.xmark,
                      size: 13,
                      color: _cream,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _thumb(GroceryItem item) {
    final n = _slots.where((s) => s == item).length;
    return Semantics(
      container: true,
      button: true,
      label: 'Add ${item.name} to the box',
      value: n > 0 ? '$n in the box' : null,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          _touched = true;
          _fill(item);
        },
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: item.tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ProduceArt(item.produce, shadow: false),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 28,
              // A word a line, shrunk to fit, so a long one never breaks.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.name.toUpperCase().replaceAll(' ', '\n'),
                  textAlign: TextAlign.center,
                  style: AppText.footnote.copyWith(
                    fontSize: 9.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: _cream,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: n > 0 ? _cream : const Color(0x00000000),
                border: Border.all(
                  color: n > 0 ? _cream : _cream.withAlpha(120),
                  width: 1.5,
                ),
              ),
              child: n == 0
                  ? null
                  : n == 1
                  ? const Icon(
                      CupertinoIcons.checkmark_alt,
                      size: 14,
                      color: BrandColors.deepest,
                    )
                  : Text(
                      '$n',
                      style: AppText.footnote.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: BrandColors.deepest,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buyButton() {
    final left = _left;
    final ready = left == 0;
    final full = _picks.fold<int>(0, (s, p) => s + p.price);
    final label = _added
        ? 'Added to basket'
        : ready
        ? 'Add box to basket'
        : 'Pick $left more';
    return Semantics(
      container: true,
      button: true,
      enabled: ready,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: ready ? _addBox : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: ready || _added ? 1 : 0.4,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 54,
            decoration: BoxDecoration(
              color: _added ? BrandColors.mint : _cream,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodyStrong.copyWith(
                      color: BrandColors.deepest,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (ready && !_added) ...[
                  const SizedBox(width: 12),
                  Text(
                    rupees(boxPrice(_picks)),
                    style: AppText.bodyStrong.copyWith(
                      color: BrandColors.deepest,
                      fontFeatures: AppText.tabular,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    rupees(full),
                    style: AppText.footnote.copyWith(
                      color: BrandColors.deepest.withAlpha(140),
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
