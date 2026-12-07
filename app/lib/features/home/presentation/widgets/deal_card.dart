import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../queries/domain/vendor_query.dart';
import '../../../queries/presentation/query_screen.dart';
import '../../domain/grocery.dart';
import 'hero_carousel.dart' show heroInk;
import 'produce_art.dart';

/// A product on its own colour. Leans towards the finger while pressed,
/// squashes like a soft fruit when its picture is tapped, and its add
/// button turns into the count once it's in the basket.
class DealCard extends StatefulWidget {
  const DealCard({
    super.key,
    required this.item,
    required this.qty,
    required this.onAdd,
  });

  final GroceryItem item;
  final int qty;

  /// [from] is the picture's global rect, for the flight to the basket.
  final void Function(Rect from) onAdd;

  static const width = 176.0;
  static const height = 286.0;

  @override
  State<DealCard> createState() => _DealCardState();
}

class _DealCardState extends State<DealCard>
    with SingleTickerProviderStateMixin {
  final _art = GlobalKey();
  late final _poke = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  bool _down = false;
  Offset _tilt = Offset.zero;

  static final _squash = TweenSequence<Offset>([
    TweenSequenceItem(
      tween: Tween(begin: const Offset(1, 1), end: const Offset(1.08, 0.9)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: const Offset(1.08, 0.9),
        end: const Offset(0.96, 1.05),
      ),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(begin: const Offset(0.96, 1.05), end: const Offset(1, 1)),
      weight: 40,
    ),
  ]).chain(CurveTween(curve: Curves.easeInOut));

  @override
  void dispose() {
    _poke.dispose();
    super.dispose();
  }

  void _lean(PointerEvent e) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    final size = context.size;
    if (size == null) return;
    setState(() {
      _down = true;
      _tilt = Offset(
        (e.localPosition.dx / size.width - 0.5).clamp(-0.5, 0.5),
        (e.localPosition.dy / size.height - 0.5).clamp(-0.5, 0.5),
      );
    });
  }

  void _rest([PointerEvent? _]) => setState(() {
    _down = false;
    _tilt = Offset.zero;
  });

  void _add() {
    final box = _art.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    widget.onAdd(box.localToGlobal(Offset.zero) & box.size);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Listener(
      onPointerDown: _lean,
      onPointerMove: _lean,
      onPointerUp: _rest,
      onPointerCancel: _rest,
      child: TweenAnimationBuilder<Offset>(
        tween: Tween(end: _tilt),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        builder: (context, tilt, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateX(-tilt.dy * 0.22)
            ..rotateY(tilt.dx * 0.22),
          child: AnimatedScale(
            scale: _down ? 0.97 : 1,
            duration: const Duration(milliseconds: 180),
            child: child,
          ),
        ),
        child: Container(
          width: DealCard.width,
          height: DealCard.height,
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
          decoration: BoxDecoration(
            color: item.tint,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1B2A12).withAlpha(_down ? 46 : 18),
                blurRadius: _down ? 26 : 14,
                offset: Offset(0, _down ? 14 : 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      maxLines: 2,
                      style: AppText.title.copyWith(
                        fontSize: 20,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        color: heroInk,
                      ),
                    ),
                  ),
                  _AskButton(item: item),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                item.unit,
                style: AppText.footnote.copyWith(color: heroInk.withAlpha(170)),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: MediaQuery.disableAnimationsOf(context)
                      ? null
                      : () => _poke.forward(from: 0),
                  child: Center(
                    child: AnimatedBuilder(
                      animation: _poke,
                      builder: (context, child) {
                        final s = _poke.isAnimating
                            ? _squash.evaluate(_poke)
                            : const Offset(1, 1);
                        return Transform(
                          alignment: Alignment.bottomCenter,
                          transform: Matrix4.diagonal3Values(s.dx, s.dy, 1),
                          child: child,
                        );
                      },
                      child: SizedBox.square(
                        key: _art,
                        dimension: 118,
                        child: ProduceArt(item.produce),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.was != null)
                          Text(
                            rupees(item.was!),
                            style: AppText.footnote.copyWith(
                              fontSize: 12,
                              color: heroInk.withAlpha(140),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        Text(
                          rupees(item.price),
                          style: AppText.figure.copyWith(
                            fontSize: 22,
                            color: heroInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AddButton(qty: widget.qty, label: item.name, onTap: _add),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The round + that shows how many are in the basket once there are some.
class AddButton extends StatefulWidget {
  const AddButton({
    super.key,
    required this.qty,
    required this.label,
    required this.onTap,
  });

  final int qty;
  final String label;
  final VoidCallback onTap;

  @override
  State<AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<AddButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final has = widget.qty > 0;
    return Semantics(
      container: true,
      button: true,
      label: 'Add ${widget.label} to basket',
      value: has ? '${widget.qty} in basket' : null,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.88 : 1,
          duration: const Duration(milliseconds: 140),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: AppMotion.curve,
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: has ? BrandColors.green : heroInk,
              shape: BoxShape.circle,
              border: Border.all(color: BrandColors.white, width: 2),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: has
                  ? Text(
                      '${widget.qty}',
                      key: ValueKey(widget.qty),
                      style: AppText.bodyStrong.copyWith(
                        color: BrandColors.white,
                        fontFeatures: AppText.tabular,
                      ),
                    )
                  : const Icon(
                      CupertinoIcons.add,
                      key: ValueKey('plus'),
                      size: 20,
                      color: BrandColors.white,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks a vendor about this item on WhatsApp.
class _AskButton extends StatelessWidget {
  const _AskButton({required this.item});

  final GroceryItem item;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Ask a vendor about ${item.name} on WhatsApp',
    excludeSemantics: true,
    child: CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(32),
      onPressed: () => QueryScreen.open(
        context,
        bulk: false,
        items: [QueryItem(name: item.name, quantity: 1, unit: item.unit)],
      ),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: heroInk.withAlpha(22),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          CupertinoIcons.chat_bubble_text_fill,
          size: 17,
          color: heroInk,
        ),
      ),
    ),
  );
}
