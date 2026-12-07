import 'dart:ui' show Color;

/// The pictures the app can draw (see `ProduceArt`).
enum Produce {
  avocado,
  mango,
  strawberry,
  lemon,
  tomato,
  carrot,
  brinjal,
  milk,
  eggs,
  bread,
}

enum Aisle {
  all('All'),
  fruits('Fruits'),
  vegetables('Vegetables'),
  dairy('Dairy & eggs'),
  bakery('Bakery');

  const Aisle(this.label);

  final String label;
}

class GroceryItem {
  const GroceryItem({
    required this.id,
    required this.name,
    required this.produce,
    required this.aisle,
    required this.unit,
    required this.price,
    required this.tint,
    required this.note,
    this.was,
  });

  final String id;
  final String name;
  final Produce produce;
  final Aisle aisle;

  /// What one unit is, e.g. "500 g".
  final String unit;

  /// In rupees.
  final int price;

  /// The price before the deal, if there is one.
  final int? was;

  /// Pale background colour of the item's card.
  final Color tint;

  /// One short line about it.
  final String note;
}

/// What's in the shop. Lives in the app until the API has a catalogue.
abstract final class Catalog {
  static const avocado = GroceryItem(
    id: 'avocado',
    name: 'Hass avocado',
    produce: Produce.avocado,
    aisle: Aisle.fruits,
    unit: '2 pcs',
    price: 149,
    was: 189,
    tint: Color(0xFFCDE6A8),
    note: 'Ripe in two days',
  );
  static const mango = GroceryItem(
    id: 'mango',
    name: 'Alphonso mango',
    produce: Produce.mango,
    aisle: Aisle.fruits,
    unit: '1 kg',
    price: 349,
    was: 420,
    tint: Color(0xFFFFDB8E),
    note: 'From Ratnagiri this week',
  );
  static const strawberry = GroceryItem(
    id: 'strawberry',
    name: 'Strawberries',
    produce: Produce.strawberry,
    aisle: Aisle.fruits,
    unit: '200 g',
    price: 99,
    was: 129,
    tint: Color(0xFFF9BCC1),
    note: 'Picked in Mahabaleshwar',
  );
  static const lemon = GroceryItem(
    id: 'lemon',
    name: 'Lemons',
    produce: Produce.lemon,
    aisle: Aisle.fruits,
    unit: '250 g',
    price: 39,
    tint: Color(0xFFF5E98F),
    note: 'Thin skin, lots of juice',
  );
  static const tomato = GroceryItem(
    id: 'tomato',
    name: 'Vine tomatoes',
    produce: Produce.tomato,
    aisle: Aisle.vegetables,
    unit: '500 g',
    price: 45,
    was: 60,
    tint: Color(0xFFF7AD98),
    note: 'Kept on the vine',
  );
  static const carrot = GroceryItem(
    id: 'carrot',
    name: 'Ooty carrots',
    produce: Produce.carrot,
    aisle: Aisle.vegetables,
    unit: '500 g',
    price: 52,
    was: 65,
    tint: Color(0xFFF8C791),
    note: 'Sweet and crunchy',
  );
  static const brinjal = GroceryItem(
    id: 'brinjal',
    name: 'Baby brinjal',
    produce: Produce.brinjal,
    aisle: Aisle.vegetables,
    unit: '250 g',
    price: 38,
    tint: Color(0xFFD7C3EC),
    note: 'For bharwa baingan',
  );
  static const milk = GroceryItem(
    id: 'milk',
    name: 'Farm milk',
    produce: Produce.milk,
    aisle: Aisle.dairy,
    unit: '1 L',
    price: 72,
    tint: Color(0xFFD6E9F5),
    note: 'Delivered chilled',
  );
  static const eggs = GroceryItem(
    id: 'eggs',
    name: 'Free range eggs',
    produce: Produce.eggs,
    aisle: Aisle.dairy,
    unit: '6 pcs',
    price: 84,
    was: 96,
    tint: Color(0xFFF4E4C9),
    note: 'From farms near Nashik',
  );
  static const bread = GroceryItem(
    id: 'bread',
    name: 'Sourdough loaf',
    produce: Produce.bread,
    aisle: Aisle.bakery,
    unit: '400 g',
    price: 120,
    tint: Color(0xFFEDCFA3),
    note: 'Baked this morning',
  );

  static const all = [
    avocado,
    mango,
    strawberry,
    tomato,
    milk,
    carrot,
    bread,
    lemon,
    eggs,
    brinjal,
  ];

  /// The picks the home carousel turns through.
  static const picks = [
    avocado,
    mango,
    strawberry,
    tomato,
    lemon,
    carrot,
    brinjal,
  ];

  /// What can go in a build-your-own box.
  static const boxChoices = [avocado, mango, strawberry, lemon, carrot];
  static const boxSize = 3;

  /// Taken off the price of a full box.
  static const boxSaving = 49;
}

/// "₹1,249".
String rupees(int amount) {
  final digits = amount.abs().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
    grouped.write(digits[i]);
  }
  return '${amount < 0 ? '-' : ''}₹$grouped';
}
