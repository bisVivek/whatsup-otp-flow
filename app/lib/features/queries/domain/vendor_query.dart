/// A grocery store the buyer can ask on WhatsApp.
class Vendor {
  const Vendor({required this.id, required this.name, this.area, this.phone});

  factory Vendor.fromJson(Map<String, dynamic> json) => Vendor(
    id: json['id'] as int,
    name: json['name'] as String,
    area: json['area'] as String?,
    phone: json['phone'] as String?,
  );

  final int id;
  final String name;
  final String? area;

  /// The WhatsApp number queries go to, e.g. 918171152213.
  final String? phone;

  /// "+91 81711 52213" for Indian numbers, the digits with a "+" otherwise.
  String? get displayPhone {
    final p = phone;
    if (p == null) return null;
    if (p.length == 12 && p.startsWith('91')) {
      return '+91 ${p.substring(2, 7)} ${p.substring(7)}';
    }
    return '+$p';
  }

  /// "AB" from "Ab Cd", for the store's badge.
  String get initials => name
      .split(RegExp(r"[\s']+"))
      .where((w) => w.isNotEmpty && w != 's')
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();
}

/// One line of a query: how many of what pack.
class QueryItem {
  const QueryItem({required this.name, required this.quantity, this.unit});

  factory QueryItem.fromJson(Map<String, dynamic> json) => QueryItem(
    name: json['name'] as String,
    quantity: json['quantity'] as int,
    unit: json['unit'] as String?,
  );

  final String name;
  final int quantity;

  /// The pack, e.g. "1 kg".
  final String? unit;

  QueryItem withQuantity(int quantity) =>
      QueryItem(name: name, quantity: quantity, unit: unit);

  String get label => unit == null ? '$quantity' : '$quantity × $unit';

  Map<String, dynamic> toJson() => {
    'name': name,
    'quantity': quantity,
    'unit': ?unit,
  };
}

/// A query as it went to one vendor.
class SentQuery {
  const SentQuery({
    required this.id,
    required this.batch,
    required this.vendor,
    required this.items,
    required this.sent,
    this.budget,
    this.message,
    this.sentAt,
  });

  factory SentQuery.fromJson(Map<String, dynamic> json) => SentQuery(
    id: json['id'] as int,
    batch: json['batch'] as String,
    vendor: Vendor.fromJson(json['vendor'] as Map<String, dynamic>),
    items: [
      for (final i in json['items'] as List)
        QueryItem.fromJson(i as Map<String, dynamic>),
    ],
    budget: json['budget'] as int?,
    message: json['message'] as String?,
    sent: json['status'] == 'sent',
    sentAt: DateTime.tryParse(json['sent_at'] as String? ?? '')?.toLocal(),
  );

  final int id;

  /// Shared by the rows of one bulk query.
  final String batch;
  final Vendor vendor;
  final List<QueryItem> items;
  final int? budget;
  final String? message;

  /// Whether WhatsApp took the message.
  final bool sent;
  final DateTime? sentAt;
}

class QuerySendResult {
  const QuerySendResult({required this.message, required this.deliveries});

  final String message;
  final List<SentQuery> deliveries;
}
