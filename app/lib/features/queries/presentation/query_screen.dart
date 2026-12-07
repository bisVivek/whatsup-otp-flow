import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../ui/app_button.dart';
import '../../../ui/app_text_field.dart';
import '../../../ui/grouped_section.dart';
import '../../../ui/inline_message.dart';
import '../../../ui/slow_hint.dart';
import '../../home/domain/grocery.dart';
import '../data/queries_repository.dart';
import '../domain/vendor_query.dart';
import 'sent_queries_screen.dart';

/// Ask vendors for a quote on WhatsApp.
///
/// Single: one item to the one vendor picked. Bulk: every item to every
/// vendor ticked, all of them to start with. Each vendor gets its own
/// WhatsApp message with the buyer's number to reply to.
class QueryScreen extends ConsumerStatefulWidget {
  const QueryScreen({
    super.key,
    required this.items,
    required this.bulk,
    this.vendorId,
  });

  final List<QueryItem> items;
  final bool bulk;

  /// The store to start with; otherwise the first, or all for bulk.
  final int? vendorId;

  static Future<void> open(
    BuildContext context, {
    required List<QueryItem> items,
    required bool bulk,
    int? vendorId,
  }) => Navigator.of(context, rootNavigator: true).push(
    CupertinoPageRoute<void>(
      builder: (_) => QueryScreen(items: items, bulk: bulk, vendorId: vendorId),
    ),
  );

  @override
  ConsumerState<QueryScreen> createState() => _QueryScreenState();
}

class _QueryScreenState extends ConsumerState<QueryScreen> {
  late List<QueryItem> _items = [...widget.items];
  final _budget = TextEditingController();
  final _note = TextEditingController();
  Set<int>? _picked;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _budget.dispose();
    _note.dispose();
    super.dispose();
  }

  void _toggle(Vendor v) => setState(() {
    _error = null;
    final picked = {...?_picked};
    if (!widget.bulk) {
      _picked = {v.id};
    } else if (!picked.remove(v.id)) {
      _picked = picked..add(v.id);
    } else {
      _picked = picked;
    }
  });

  /// Shop items not in the query yet.
  List<GroceryItem> get _addable => [
    for (final g in Catalog.all)
      if (!_items.any((i) => i.name == g.name)) g,
  ];

  Future<void> _addItem() async {
    final picked = await showCupertinoModalPopup<GroceryItem>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Add an item to the query'),
        actions: [
          for (final g in _addable)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, g),
              child: Text('${g.name} · ${g.unit}'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (picked == null) return;
    setState(() {
      _error = null;
      _items = [
        ..._items,
        QueryItem(name: picked.name, quantity: 1, unit: picked.unit),
      ];
    });
  }

  void _step(int i, int by) => setState(() {
    final q = (_items[i].quantity + by).clamp(1, 10000);
    _items = [..._items]..[i] = _items[i].withQuantity(q);
  });

  Future<void> _send(List<Vendor> vendors) async {
    final ids = [
      for (final v in vendors)
        if (_picked!.contains(v.id)) v.id,
    ];
    if (ids.isEmpty) {
      setState(() => _error = 'Pick at least one store');
      return;
    }
    if (_items.isEmpty) {
      setState(() => _error = 'Add at least one item');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final note = _note.text.trim();
      final result = await ref
          .read(queriesRepositoryProvider)
          .send(
            vendorIds: ids,
            items: _items,
            budget: int.tryParse(_budget.text),
            message: note.isEmpty ? null : note,
          );
      ref.invalidate(sentQueriesProvider);
      if (mounted) await _done(result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _done(QuerySendResult result) async {
    final allSent = result.deliveries.every((d) => d.sent);
    final open = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(allSent ? 'Query sent' : result.message),
        content: Padding(
          padding: const EdgeInsets.only(top: AppSpace.x2),
          child: Column(
            children: [
              for (final d in result.deliveries)
                Text(
                  '${d.sent ? '✓' : '✗'} ${d.vendor.name}'
                  '${d.sent ? '' : " (couldn't send)"}',
                ),
              const SizedBox(height: AppSpace.x2),
              const Text('Stores reply to you on WhatsApp.'),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Done'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Your queries'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    final nav = Navigator.of(context);
    if (open ?? false) {
      nav.pushReplacement(
        CupertinoPageRoute<void>(builder: (_) => const SentQueriesScreen()),
      );
    } else {
      nav.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendors = ref.watch(vendorsProvider);
    final ink = context.c(AppColors.textPrimary);
    final muted = context.c(AppColors.textSecondary);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.bulk ? 'Bulk WhatsApp query' : 'WhatsApp query'),
      ),
      child: SafeArea(
        child: vendors.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (e, _) => _Retry(
            message: e is ApiException ? e.message : "Couldn't load stores",
            onRetry: () => ref.invalidate(vendorsProvider),
          ),
          data: (list) {
            _picked ??= widget.vendorId != null
                ? {widget.vendorId!}
                : widget.bulk
                ? {for (final v in list) v.id}
                : {if (list.isNotEmpty) list.first.id};
            return ListView(
              padding: const EdgeInsets.all(AppSpace.page),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text(
                  widget.bulk
                      ? 'One query with all these items goes to every store '
                            'you tick, each on WhatsApp.'
                      : 'Ask a store for its best price on WhatsApp.',
                  style: AppText.callout.copyWith(color: muted),
                ),
                const SizedBox(height: AppSpace.x5),
                GroupedSection(
                  header: _items.length == 1 ? 'ITEM' : 'ITEMS',
                  children: [
                    for (final (i, item) in _items.indexed)
                      GroupedRow(
                        title: item.name,
                        trailing: _Stepper(
                          label: item.label,
                          name: item.name,
                          onMinus: _sending ? null : () => _step(i, -1),
                          onPlus: _sending ? null : () => _step(i, 1),
                        ),
                      ),
                    if (_addable.isNotEmpty)
                      GroupedRow(
                        icon: CupertinoIcons.plus,
                        title: 'Add item',
                        onTap: _sending ? null : _addItem,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.x5),
                GroupedSection(
                  header: widget.bulk ? 'SEND TO' : 'STORE',
                  children: [
                    for (final v in list)
                      GroupedRow(
                        title: v.name,
                        value: v.displayPhone ?? v.area,
                        onTap: _sending ? null : () => _toggle(v),
                        trailing: Semantics(
                          checked: _picked!.contains(v.id),
                          child: Icon(
                            _picked!.contains(v.id)
                                ? CupertinoIcons.check_mark_circled_solid
                                : CupertinoIcons.circle,
                            color: _picked!.contains(v.id)
                                ? context.c(AppColors.accent)
                                : context.c(AppColors.textMuted),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.x5),
                AppTextField(
                  controller: _budget,
                  label: 'Budget (₹, optional)',
                  placeholder: 'e.g. 5000',
                  icon: CupertinoIcons.money_dollar_circle,
                  keyboardType: TextInputType.number,
                  enabled: !_sending,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                ),
                const SizedBox(height: AppSpace.x4),
                AppTextField(
                  controller: _note,
                  label: 'Message (optional)',
                  placeholder: 'Delivery date, quality, packing…',
                  icon: CupertinoIcons.text_bubble,
                  enabled: !_sending,
                  inputFormatters: [LengthLimitingTextInputFormatter(500)],
                ),
                InlineMessage(message: _error),
                const SizedBox(height: AppSpace.x6),
                AppButton(
                  label: _picked!.length > 1
                      ? 'Send to ${_picked!.length} stores'
                      : 'Send on WhatsApp',
                  loading: _sending,
                  onPressed: list.isEmpty ? null : () => _send(list),
                ),
                SlowHint(waiting: _sending),
                const SizedBox(height: AppSpace.x3),
                Text(
                  'Your name and WhatsApp number go with the query so stores '
                  'can reply.',
                  textAlign: TextAlign.center,
                  style: AppText.footnote.copyWith(
                    color: context.c(AppColors.textMuted),
                  ),
                ),
                if (list.isEmpty)
                  Text(
                    'No stores yet',
                    style: AppText.body.copyWith(color: ink),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.name,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String name;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final accent = context.c(AppColors.accent);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(36),
          onPressed: onMinus,
          child: Icon(
            CupertinoIcons.minus_circle,
            color: accent,
            semanticLabel: 'One less $name',
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppText.bodyStrong.copyWith(
              color: context.c(AppColors.textPrimary),
              fontFeatures: AppText.tabular,
            ),
          ),
        ),
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(36),
          onPressed: onPlus,
          child: Icon(
            CupertinoIcons.plus_circle,
            color: accent,
            semanticLabel: 'One more $name',
          ),
        ),
      ],
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.page),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(
              color: context.c(AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: AppSpace.x4),
          AppButton.secondary(
            label: 'Try again',
            expand: false,
            onPressed: onRetry,
          ),
        ],
      ),
    ),
  );
}
