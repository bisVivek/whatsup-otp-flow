import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/vendor_query.dart';

class QueriesRepository {
  QueriesRepository(this._api);

  final ApiClient _api;

  Future<List<Vendor>> vendors() async {
    final json = await _api.get('/vendors');
    return [
      for (final v in json['data'] as List)
        Vendor.fromJson(v as Map<String, dynamic>),
    ];
  }

  /// One query to every vendor in [vendorIds]: a WhatsApp message each.
  Future<QuerySendResult> send({
    required List<int> vendorIds,
    required List<QueryItem> items,
    int? budget,
    String? message,
  }) async {
    final json = await _api.post('/queries', {
      'vendor_ids': vendorIds,
      'items': [for (final i in items) i.toJson()],
      'budget': ?budget,
      'message': ?message,
    });
    return QuerySendResult(
      message: json['message'] as String? ?? '',
      deliveries: _parse(json['data']),
    );
  }

  Future<List<SentQuery>> sent() async =>
      _parse((await _api.get('/queries'))['data']);

  List<SentQuery> _parse(Object? data) => [
    for (final q in data as List) SentQuery.fromJson(q as Map<String, dynamic>),
  ];
}

final queriesRepositoryProvider = Provider<QueriesRepository>(
  (ref) => QueriesRepository(ref.watch(apiClientProvider)),
);

final vendorsProvider = FutureProvider.autoDispose<List<Vendor>>(
  (ref) => ref.watch(queriesRepositoryProvider).vendors(),
);

final sentQueriesProvider = FutureProvider.autoDispose<List<SentQuery>>(
  (ref) => ref.watch(queriesRepositoryProvider).sent(),
);
