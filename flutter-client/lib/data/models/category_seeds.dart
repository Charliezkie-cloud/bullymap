typedef CategorySeed = ({
  String code,
  String name,
  String? iconKey,
  int sortOrder,
});

const List<CategorySeed> categorySeeds = [
  (
    code: 'RESTAURANTS',
    name: 'Restaurants',
    iconKey: 'restaurant',
    sortOrder: 10,
  ),
  (
    code: 'GAS_STATIONS',
    name: 'Gas Stations',
    iconKey: 'local_gas_station',
    sortOrder: 20,
  ),
  (code: 'HOTELS', name: 'Hotels', iconKey: 'hotel', sortOrder: 30),
  (code: 'PARKING', name: 'Parking', iconKey: 'local_parking', sortOrder: 40),
  (code: 'SCHOOL', name: 'School', iconKey: 'school', sortOrder: 50),
  (code: 'BAR', name: 'Bar', iconKey: 'local_bar', sortOrder: 60),
  (code: 'SALON', name: 'Salon', iconKey: 'content_cut', sortOrder: 70),
  (code: 'MARKET', name: 'Market', iconKey: 'storefront', sortOrder: 80),
  (code: 'MALL', name: 'Mall', iconKey: 'local_mall', sortOrder: 90),
  (code: 'STORE', name: 'Store', iconKey: 'shopping_bag', sortOrder: 100),
];

String localCategoryCode(String label, Set<String> usedCodes) {
  final slug = label
      .trim()
      .toUpperCase()
      .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  final safeSlug = slug.isEmpty
      ? 'UNCATEGORIZED'
      : slug.substring(0, slug.length > 35 ? 35 : slug.length);
  final base = 'LOCAL_$safeSlug';
  var code = base;
  var suffix = 2;

  while (usedCodes.contains(code)) {
    code = '${base}_$suffix';
    suffix++;
  }

  return code;
}
