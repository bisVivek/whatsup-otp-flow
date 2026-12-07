import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../home/domain/grocery.dart';
import '../data/queries_repository.dart';
import '../domain/vendor_query.dart';

/// The queries this buyer sent, newest first: one card per query, with
/// whether WhatsApp took it for each vendor.
class SentQueriesScreen extends ConsumerWidget {
  const SentQueriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sent = ref.watch(sentQueriesProvider);
    final muted = context.c(AppColors.textSecondary);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Your WhatsApp queries'),
      ),
      child: SafeArea(
        child: sent.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (e, _) => Center(
            child: CupertinoButton(
              onPressed: () => ref.invalidate(sentQueriesProvider),
              child: Text(
                '${e is ApiException ? e.message : "Couldn't load queries"}\n'
                'Tap to try again',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (rows) {
            if (rows.isEmpty) {
              return Center(
                child: Text(
                  'No queries yet. Ask a vendor from any deal, or send your '
                  'basket to all vendors.',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: muted),
                ),
              );
            }
            final batches = <String, List<SentQuery>>{};
            for (final r in rows) {
              (batches[r.batch] ??= []).add(r);
            }
            return CustomScrollView(
              slivers: [
                CupertinoSliverRefreshControl(
                  onRefresh: () => ref.refresh(sentQueriesProvider.future),
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(AppSpace.page),
                  sliver: SliverList.separated(
                    itemCount: batches.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpace.x3),
                    itemBuilder: (context, i) =>
                        _QueryCard(batches.values.elementAt(i)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _QueryCard extends StatelessWidget {
  const _QueryCard(this.rows);

  final List<SentQuery> rows;

  @override
  Widget build(BuildContext context) {
    final first = rows.first;
    final ink = context.c(AppColors.textPrimary);
    final muted = context.c(AppColors.textSecondary);
    final when = first.sentAt;

    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.x4),
        decoration: BoxDecoration(
          color: context.c(AppColors.card),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  rows.length > 1 ? 'Bulk query' : 'Query',
                  style: AppText.label.copyWith(color: muted),
                ),
                const Spacer(),
                if (when != null)
                  Text(
                    '${when.day}/${when.month} · '
                    '${when.hour.toString().padLeft(2, '0')}:'
                    '${when.minute.toString().padLeft(2, '0')}',
                    style: AppText.footnote.copyWith(color: muted),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.x2),
            for (final item in first.items)
              Text(
                '${item.name}  ·  ${item.label}',
                style: AppText.bodyStrong.copyWith(color: ink),
              ),
            if (first.budget != null || first.message != null) ...[
              const SizedBox(height: AppSpace.x1),
              Text(
                [
                  if (first.budget != null) 'Budget ${rupees(first.budget!)}',
                  ?first.message,
                ].join(' · '),
                style: AppText.footnote.copyWith(color: muted),
              ),
            ],
            const SizedBox(height: AppSpace.x3),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.x1),
                child: Row(
                  children: [
                    Icon(
                      r.sent
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.exclamationmark_circle_fill,
                      size: 18,
                      color: context.c(
                        r.sent ? AppColors.positive : AppColors.negative,
                      ),
                    ),
                    const SizedBox(width: AppSpace.x2),
                    Expanded(
                      child: Text(
                        r.vendor.name,
                        style: AppText.body.copyWith(color: ink),
                      ),
                    ),
                    Text(
                      r.sent ? 'Sent on WhatsApp' : "Couldn't send",
                      style: AppText.footnote.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
